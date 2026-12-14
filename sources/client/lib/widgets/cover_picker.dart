import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/data/database/tables/media_items.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Manages locally cached cover thumbnails under the app support directory.
abstract final class CoverCache {
  static const String _dirName = 'covers';

  static Future<Directory> _coversDirectory() async {
    final supportDir = await getApplicationSupportDirectory();
    final dir = Directory(p.join(supportDir.path, _dirName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Downloads an image from [rawUrl] and writes it into local app storage.
  static Future<String> cacheFromUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null ||
        !(uri.isScheme('http') || uri.isScheme('https')) ||
        uri.host.isEmpty) {
      throw const FormatException('Enter a valid http or https image URL');
    }

    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw HttpException('Download failed (HTTP ${response.statusCode})');
    }

    final contentType = response.headers['content-type']
        ?.split(';')
        .first
        .trim()
        .toLowerCase();
    if (contentType != null &&
        contentType.isNotEmpty &&
        !contentType.startsWith('image/') &&
        contentType != 'application/octet-stream') {
      throw FormatException('URL did not return an image ($contentType)');
    }

    if (response.bodyBytes.isEmpty) {
      throw const FormatException('Downloaded image is empty');
    }

    final ext =
        _extensionForMime(contentType) ??
        _normalizedExtension(uri.path) ??
        '.img';
    return _writeBytes(response.bodyBytes, ext);
  }

  /// Copies a user-selected [XFile] into local app storage.
  static Future<String> cacheFromFile(XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const FormatException('Selected file is empty');
    }

    final ext =
        _normalizedExtension(file.name) ??
        _normalizedExtension(file.path) ??
        '.img';
    return _writeBytes(bytes, ext);
  }

  /// Deletes [filePath] if it lives inside the app's cached covers directory.
  static Future<void> deleteIfCached(String? filePath) async {
    if (filePath == null || filePath.isEmpty) return;
    try {
      final supportDir = await getApplicationSupportDirectory();
      final coversDir = p.join(supportDir.path, _dirName);
      if (p.isWithin(coversDir, filePath)) {
        final file = File(filePath);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (_) {
      // Best-effort cleanup of orphaned cache files.
    }
  }

  static Future<String> _writeBytes(Uint8List bytes, String ext) async {
    final dir = await _coversDirectory();
    final target = File(p.join(dir.path, '${generateUuid()}$ext'));
    await target.writeAsBytes(bytes, flush: true);
    return target.path;
  }

  static String? _extensionForMime(String? mime) => switch (mime) {
    'image/jpeg' || 'image/jpg' => '.jpg',
    'image/png' => '.png',
    'image/webp' => '.webp',
    'image/gif' => '.gif',
    'image/avif' => '.avif',
    _ => null,
  };

  static String? _normalizedExtension(String rawPath) {
    final ext = p.extension(rawPath).toLowerCase();
    return switch (ext) {
      '.jpg' || '.jpeg' => '.jpg',
      '.png' || '.webp' || '.gif' || '.avif' => ext,
      _ => null,
    };
  }
}

enum _CoverSourceAction { localFile, url, remove }

/// United, tappable cover card that picks an image from a local file or URL
/// and caches the selected thumbnail locally.
class CoverPicker extends StatefulWidget {
  const CoverPicker({
    required this.path,
    required this.onChanged,
    this.loading = false,
    this.onError,
    super.key,
  });

  final String? path;
  final bool loading;
  final ValueChanged<String?> onChanged;
  final ValueChanged<String>? onError;

  @override
  State<CoverPicker> createState() => _CoverPickerState();
}

class _CoverPickerState extends State<CoverPicker> {
  static const XTypeGroup _imageTypeGroup = XTypeGroup(
    label: 'Images',
    extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif', 'avif'],
    mimeTypes: ['image/*'],
    uniformTypeIdentifiers: ['public.image'],
  );

  bool _busy = false;

  void _reportError(Object error) {
    final message = switch (error) {
      FormatException(:final message) => message,
      HttpException(:final message) => message,
      _ => error.toString(),
    };
    if (widget.onError case final onError?) {
      onError(message);
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('[COVER FAILED] $message')));
  }

  Future<void> _onTap() async {
    if (_busy || widget.loading) return;

    final hasCover = widget.path != null && widget.path!.isNotEmpty;
    final action = await showDialog<_CoverSourceAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Title image'),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.folder_open_outlined),
              title: const Text('From local file'),
              onTap: () =>
                  Navigator.of(context).pop(_CoverSourceAction.localFile),
            ),
            ListTile(
              leading: const Icon(Icons.link),
              title: const Text('From URL'),
              onTap: () => Navigator.of(context).pop(_CoverSourceAction.url),
            ),
            if (hasCover)
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Remove image',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () =>
                    Navigator.of(context).pop(_CoverSourceAction.remove),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (!mounted || action == null) return;

    switch (action) {
      case _CoverSourceAction.localFile:
        await _pickLocalFile();
      case _CoverSourceAction.url:
        await _pickFromUrl();
      case _CoverSourceAction.remove:
        widget.onChanged(null);
    }
  }

  Future<void> _pickLocalFile() async {
    try {
      final file = await openFile(acceptedTypeGroups: const [_imageTypeGroup]);
      if (!mounted || file == null) return;

      setState(() => _busy = true);
      final cachedPath = await CoverCache.cacheFromFile(file);
      if (!mounted) {
        await CoverCache.deleteIfCached(cachedPath);
        return;
      }
      widget.onChanged(cachedPath);
    } catch (error) {
      if (mounted) _reportError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickFromUrl() async {
    final url = await showDialog<String>(
      context: context,
      builder: (_) => const _UrlInputDialog(),
    );
    if (!mounted || url == null) return;

    setState(() => _busy = true);
    try {
      final cachedPath = await CoverCache.cacheFromUrl(url);
      if (!mounted) {
        await CoverCache.deleteIfCached(cachedPath);
        return;
      }
      widget.onChanged(cachedPath);
    } catch (error) {
      if (mounted) _reportError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final busy = _busy || widget.loading;
    final source = widget.path?.trim() ?? '';

    Widget placeholder({required IconData icon, required String label}) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white54, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white38,
                  letterSpacing: 1.1,
                ),
              ),
              if (!busy) ...[
                const SizedBox(height: 10),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: primary.withValues(alpha: 0.6)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'TAP TO SET',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: primary,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.edit_outlined, size: 13, color: primary),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    Widget buildImage({
      required bool isRemote,
      required BoxFit fit,
      required ImageErrorWidgetBuilder errorBuilder,
    }) {
      return isRemote
          ? Image.network(source, fit: fit, errorBuilder: errorBuilder)
          : Image.file(File(source), fit: fit, errorBuilder: errorBuilder);
    }

    Widget buildCoverContent() {
      if (busy) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(height: 10),
              Text(
                'CACHING...',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: primary.withValues(alpha: 0.75),
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        );
      }

      if (source.isEmpty) {
        return placeholder(
          icon: Icons.add_photo_alternate_outlined,
          label: '[NO COVER]',
        );
      }

      final uri = Uri.tryParse(source);
      final isRemote =
          uri != null && (uri.isScheme('http') || uri.isScheme('https'));

      return Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: 0.25,
            child: buildImage(
              isRemote: isRemote,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          buildImage(
            isRemote: isRemote,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => placeholder(
              icon: Icons.broken_image_outlined,
              label: '[NO SIGNAL]',
            ),
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: primary.withValues(alpha: 0.5)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_outlined, size: 14, color: primary),
                    const SizedBox(width: 5),
                    Text(
                      'EDIT',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: primary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Semantics(
      button: true,
      label: source.isEmpty ? 'Set title image' : 'Change title image',
      child: Material(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : _onTap,
          splashColor: primary.withValues(alpha: 0.15),
          highlightColor: primary.withValues(alpha: 0.08),
          child: SizedBox(
            width: double.infinity,
            height: 186,
            child: buildCoverContent(),
          ),
        ),
      ),
    );
  }
}

class _UrlInputDialog extends StatefulWidget {
  const _UrlInputDialog();

  @override
  State<_UrlInputDialog> createState() => _UrlInputDialogState();
}

class _UrlInputDialogState extends State<_UrlInputDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Image URL'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          decoration: const InputDecoration(
            labelText: 'URL',
            hintText: 'https://...',
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            final uri = Uri.tryParse((value ?? '').trim());
            if (uri == null ||
                !(uri.isScheme('http') || uri.isScheme('https')) ||
                uri.host.isEmpty) {
              return 'Enter a valid http or https URL';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Download')),
      ],
    );
  }
}
