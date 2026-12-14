import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/data/repositories/media_repository.dart';
import 'package:media_archiver/dev/page_preview.dart';
import 'package:media_archiver/domain/media/media_item.dart';
import 'package:media_archiver/features/add_item/creators/entry_creator.dart';
import 'package:media_archiver/widgets/cover_picker.dart';
import 'package:media_archiver/widgets/crt_background.dart';

// ---------------------------------------------------------------------------
// Service
// ---------------------------------------------------------------------------

/// Entry creation service for manga, manhwa, and manhua.
class MangaEntryCreatorService implements EntryCreatorService {
  const MangaEntryCreatorService({this.suggestionProvider});

  final MangaSuggestionProvider? suggestionProvider;

  static const Color _accent = Color(0xFFE8B95A);

  static const EntryType _entryType = EntryType(
    label: 'Manga',
    icon: Icons.auto_stories_outlined,
    color: _accent,
    background: _MangaTileBackground(color: _accent),
  );

  @override
  EntryType getEntryType() => _entryType;

  @override
  Widget buildCreationWidget(BuildContext context) {
    return MangaCreationView(suggestionProvider: suggestionProvider);
  }
}

// ---------------------------------------------------------------------------
// Creation form & suggestions
// ---------------------------------------------------------------------------

/// Candidate returned by an external or local manga suggestion source.
final class MangaSuggestion {
  const MangaSuggestion({
    required this.title,
    this.tags = const [],
    this.coverImage,
    this.releaseYear,
    this.chaptersTotal,
    this.description,
  });

  final String title;
  final List<String> tags;
  final String? coverImage;
  final int? releaseYear;
  final int? chaptersTotal;
  final String? description;

  /// Comma-joined authors extracted from `author:`-prefixed tags, if any.
  String? get authorLabel {
    final authors = [
      for (final tag in tags)
        if (tag.toLowerCase().startsWith('author:'))
          tag.substring('author:'.length).trim(),
    ].where((name) => name.isNotEmpty).toList();
    return authors.isEmpty ? null : authors.join(', ');
  }
}

/// Async or synchronous lookup callback providing title suggestions as the
/// user types (e.g. MAL/Jikan or AniList search).
typedef MangaSuggestionProvider =
    FutureOr<List<MangaSuggestion>> Function(String query);

/// Step 2 form for adding a manga/manhwa/manhua entry.
class MangaCreationView extends StatefulWidget {
  const MangaCreationView({this.suggestionProvider, super.key});

  final MangaSuggestionProvider? suggestionProvider;

  @override
  State<MangaCreationView> createState() => _MangaCreationViewState();
}

class _MangaCreationViewState extends State<MangaCreationView> {
  static const Set<String> _protectedTags = {'manga'};

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nameFocusNode = FocusNode();
  final _releaseYearController = TextEditingController();
  final _tagInputController = TextEditingController();
  final _chaptersReadController = TextEditingController();
  final _chaptersTotalController = TextEditingController();
  final _descriptionController = TextEditingController();
  final List<String> _tags = [..._protectedTags];

  String? _coverPath;
  bool _cachingCover = false;
  bool _saving = false;
  bool _saved = false;
  int _coverRequestId = 0;

  @override
  void dispose() {
    if (!_saved && _coverPath != null) {
      unawaited(CoverCache.deleteIfCached(_coverPath));
    }
    _nameController.dispose();
    _nameFocusNode.dispose();
    _releaseYearController.dispose();
    _tagInputController.dispose();
    _chaptersReadController.dispose();
    _chaptersTotalController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _mergeTags(Iterable<String> candidates) {
    final existing = _tags.map((t) => t.toLowerCase()).toSet();
    final added = <String>[];
    for (final candidate in candidates) {
      final normalized = _normalizeTag(candidate);
      if (normalized == null) continue;
      if (existing.add(normalized.toLowerCase())) {
        added.add(normalized);
      }
    }
    if (added.isNotEmpty) {
      setState(() => _tags.addAll(added));
    }
  }

  String? _normalizeTag(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final colonIndex = trimmed.indexOf(':');
    if (colonIndex >= 0) {
      final prefix = trimmed.substring(0, colonIndex).trim().toLowerCase();
      final value = trimmed.substring(colonIndex + 1).trim();
      if (prefix.isEmpty || value.isEmpty) return null;
      return '$prefix:$value';
    }
    return trimmed.toLowerCase();
  }

  void _addTags(String raw) {
    final parts = raw.split(',');
    _mergeTags(parts);
    _tagInputController.clear();
  }

  bool _isProtected(String tag) => _protectedTags.contains(tag.toLowerCase());

  void _removeTag(String tag) {
    if (_isProtected(tag)) return;
    setState(() => _tags.remove(tag));
  }

  void _setCoverPath(String? newPath) {
    final previous = _coverPath;
    setState(() => _coverPath = newPath);
    if (previous != null && previous != newPath) {
      unawaited(CoverCache.deleteIfCached(previous));
    }
  }

  Future<void> _cacheSuggestedCover(String url) async {
    final requestId = ++_coverRequestId;
    setState(() => _cachingCover = true);
    try {
      final cachedPath = await CoverCache.cacheFromUrl(url);
      if (!mounted || requestId != _coverRequestId) {
        unawaited(CoverCache.deleteIfCached(cachedPath));
        return;
      }
      _setCoverPath(cachedPath);
    } catch (error) {
      if (!mounted || requestId != _coverRequestId) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('[COVER FAILED] $error')),
      );
    } finally {
      if (mounted && requestId == _coverRequestId) {
        setState(() => _cachingCover = false);
      }
    }
  }

  void _applySuggestion(MangaSuggestion suggestion) {
    _nameController.text = suggestion.title;
    if (suggestion.releaseYear case final year?) {
      _releaseYearController.text = year.toString();
    }
    if (suggestion.tags.isNotEmpty) {
      _mergeTags(suggestion.tags);
    }
    if (suggestion.coverImage case final cover? when cover.isNotEmpty) {
      unawaited(_cacheSuggestedCover(cover));
    }
    if (suggestion.chaptersTotal case final total?) {
      _chaptersTotalController.text = total.toString();
    }
    if (suggestion.description case final description?
        when description.isNotEmpty) {
      _descriptionController.text = description;
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final repository = context.read<MediaRepository>();
    final title = _nameController.text.trim();
    final releaseYear = int.tryParse(_releaseYearController.text.trim());
    final chaptersTotal = int.tryParse(_chaptersTotalController.text);
    final description = _descriptionController.text.trim();
    // Tags and chaptersRead (defaults to 0 when omitted) are captured in the
    // form and will be persisted once the schema includes tags and progress.

    setState(() => _saving = true);
    try {
      await repository.add(
        (id, now) => Book(
          id: id,
          title: title,
          coverImage: _coverPath,
          releaseYear: releaseYear,
          chapterCount: chaptersTotal,
          description: description.isEmpty ? null : description,
          createdAt: now,
          updatedAt: now,
        ),
      );
      _saved = true;
      if (mounted) context.pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('[SAVE FAILED] $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          CoverPicker(
            path: _coverPath,
            loading: _cachingCover,
            onChanged: (newPath) {
              _coverRequestId++;
              _cachingCover = false;
              _setCoverPath(newPath);
            },
            onError: (message) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('[COVER FAILED] $message')),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _NameAutocompleteField(
                  controller: _nameController,
                  focusNode: _nameFocusNode,
                  suggestionProvider: widget.suggestionProvider,
                  onSelected: _applySuggestion,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _releaseYearController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Release year',
                    hintText: 'e.g. 1997',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) return null;
                    final year = int.tryParse(trimmed);
                    if (year == null || year <= 0) {
                      return 'Enter a valid year';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _TagsInputCard(
                  tags: _tags,
                  protectedTags: _protectedTags,
                  inputController: _tagInputController,
                  onAdd: _addTags,
                  onRemove: _removeTag,
                ),
                const SizedBox(height: 16),
                _ChaptersInputCard(
                  readController: _chaptersReadController,
                  totalController: _chaptersTotalController,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: (_saving || _cachingCover) ? null : _save,
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TagsInputCard extends StatelessWidget {
  const _TagsInputCard({
    required this.tags,
    required this.inputController,
    required this.onAdd,
    required this.onRemove,
    this.protectedTags = const {},
  });

  final List<String> tags;
  final Set<String> protectedTags;
  final TextEditingController inputController;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primary = colorScheme.primary;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.7)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TAGS',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                color: primary.withValues(alpha: 0.85),
              ),
            ),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tag in tags) ...[
                    Builder(
                      builder: (_) {
                        final isProtected = protectedTags.contains(
                          tag.toLowerCase(),
                        );
                        return _TagChip(
                          tag: tag,
                          protected: isProtected,
                          onRemove: isProtected ? null : () => onRemove(tag),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 10),
            Container(
              height: 36,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: colorScheme.outline.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => onAdd(inputController.text),
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(4),
                    ),
                    child: SizedBox(
                      width: 34,
                      height: 36,
                      child: Icon(
                        Icons.add,
                        size: 16,
                        color: primary.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: inputController,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontSize: 12,
                      ),
                      textInputAction: TextInputAction.done,
                      onChanged: (value) {
                        if (value.contains(',')) {
                          onAdd(value);
                        }
                      },
                      onSubmitted: onAdd,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.only(right: 10),
                        hintText: 'Add tag or prefix:value',
                        hintStyle: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.55,
                          ),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.tag, this.protected = false, this.onRemove});

  static const Color _protectedAccent = Color(0xFF7AD7D0);

  final String tag;
  final bool protected;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primary = colorScheme.primary;
    final colonIndex = tag.indexOf(':');
    final isNamespaced = colonIndex > 0 && colonIndex < tag.length - 1;
    final accent = protected
        ? _protectedAccent
        : (isNamespaced ? MangaEntryCreatorService._accent : primary);
    final fillAlpha = protected ? 0.14 : (isNamespaced ? 0.14 : 0.12);
    final borderAlpha = protected ? 0.45 : (isNamespaced ? 0.40 : 0.35);

    final chip = DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: fillAlpha),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: accent.withValues(alpha: borderAlpha)),
      ),
      child: Padding(
        padding: protected || onRemove == null
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
            : const EdgeInsets.fromLTRB(8, 4, 4, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (protected) ...[
              Icon(
                Icons.lock_outline,
                size: 11,
                color: accent.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 4),
            ],
            if (isNamespaced)
              Text.rich(
                TextSpan(
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 11),
                  children: [
                    TextSpan(
                      text: '${tag.substring(0, colonIndex + 1)} ',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextSpan(
                      text: tag.substring(colonIndex + 1),
                      style: TextStyle(color: colorScheme.onSurface),
                    ),
                  ],
                ),
              )
            else
              Text(
                tag,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 11,
                  color: accent,
                ),
              ),
            if (!protected && onRemove != null) ...[
              const SizedBox(width: 4),
              InkWell(
                onTap: onRemove,
                borderRadius: BorderRadius.circular(3),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(
                    Icons.close,
                    size: 12,
                    color: accent.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (protected) {
      return Tooltip(message: 'Protected tag', child: chip);
    }
    return chip;
  }
}

class _ChaptersInputCard extends StatelessWidget {
  const _ChaptersInputCard({
    required this.readController,
    required this.totalController,
  });

  final TextEditingController readController;
  final TextEditingController totalController;

  void _stepRead(int delta) {
    final current = int.tryParse(readController.text) ?? 0;
    final next = math.max(0, current + delta);
    readController.value = TextEditingValue(
      text: next.toString(),
      selection: TextSelection.collapsed(offset: next.toString().length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primary = colorScheme.primary;

    Widget buildNumberBox({
      required TextEditingController controller,
      required String hintText,
      required TextInputAction textInputAction,
      bool bold = false,
    }) {
      return Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: colorScheme.outline.withValues(alpha: 0.55),
          ),
        ),
        child: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textInputAction: textInputAction,
          textAlign: TextAlign.center,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
            hintText: hintText,
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ),
        ),
      );
    }

    Text buildMicroCaption(String label) => Text(
      label,
      style: theme.textTheme.labelSmall?.copyWith(
        fontSize: 10,
        letterSpacing: 1.4,
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.7)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CHAPTERS',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                color: primary.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StepperButton(
                          icon: Icons.remove,
                          tooltip: 'Decrease chapters read',
                          onTap: () => _stepRead(-1),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 64,
                          child: buildNumberBox(
                            controller: readController,
                            hintText: '0',
                            textInputAction: TextInputAction.next,
                            bold: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _StepperButton(
                          icon: Icons.add,
                          tooltip: 'Increase chapters read',
                          onTap: () => _stepRead(1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    buildMicroCaption('READ'),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: SizedBox(
                    height: 36,
                    child: Center(
                      child: Text(
                        '/',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 18,
                          color: colorScheme.outline.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      buildNumberBox(
                        controller: totalController,
                        hintText: '—',
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 6),
                      buildMicroCaption('TOTAL'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      label: tooltip,
      child: Material(
        color: primary.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: BorderSide(color: primary.withValues(alpha: 0.35)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 16, color: primary),
          ),
        ),
      ),
    );
  }
}

class _NameAutocompleteField extends StatefulWidget {
  const _NameAutocompleteField({
    required this.controller,
    required this.focusNode,
    required this.suggestionProvider,
    required this.onSelected,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final MangaSuggestionProvider? suggestionProvider;
  final ValueChanged<MangaSuggestion> onSelected;

  @override
  State<_NameAutocompleteField> createState() => _NameAutocompleteFieldState();
}

class _NameAutocompleteFieldState extends State<_NameAutocompleteField> {
  static const Duration _debounceDuration = Duration(milliseconds: 350);

  Timer? _debounce;
  Completer<Iterable<MangaSuggestion>>? _pendingCompleter;
  int _requestId = 0;
  bool _loading = false;
  String? _lastSelectedTitle;

  @override
  void dispose() {
    _debounce?.cancel();
    if (_pendingCompleter case final completer? when !completer.isCompleted) {
      completer.complete(const []);
    }
    super.dispose();
  }

  void _cancelPending() {
    _debounce?.cancel();
    _debounce = null;
    if (_pendingCompleter case final completer? when !completer.isCompleted) {
      completer.complete(const []);
    }
    _pendingCompleter = null;
  }

  Future<Iterable<MangaSuggestion>> _fetchSuggestions(
    TextEditingValue value,
  ) async {
    final query = value.text.trim();
    final provider = widget.suggestionProvider;

    if (query.length < 2 || provider == null || query == _lastSelectedTitle) {
      if (query != _lastSelectedTitle) {
        _lastSelectedTitle = null;
      }
      _cancelPending();
      if (_loading && mounted) {
        setState(() => _loading = false);
      }
      return const Iterable<MangaSuggestion>.empty();
    }

    _lastSelectedTitle = null;
    _cancelPending();

    final requestId = ++_requestId;
    final completer = Completer<Iterable<MangaSuggestion>>();
    _pendingCompleter = completer;

    if (!_loading && mounted) {
      setState(() => _loading = true);
    }

    _debounce = Timer(_debounceDuration, () async {
      try {
        final results = await provider(query);
        if (!mounted || requestId != _requestId) {
          if (!completer.isCompleted) completer.complete(const []);
          return;
        }
        setState(() => _loading = false);
        if (!completer.isCompleted) completer.complete(results);
      } catch (_) {
        if (!mounted || requestId != _requestId) {
          if (!completer.isCompleted) completer.complete(const []);
          return;
        }
        setState(() => _loading = false);
        if (!completer.isCompleted) completer.complete(const []);
      }
    });

    return completer.future;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return LayoutBuilder(
      builder: (context, constraints) => RawAutocomplete<MangaSuggestion>(
        textEditingController: widget.controller,
        focusNode: widget.focusNode,
        displayStringForOption: (option) => option.title,
        optionsBuilder: _fetchSuggestions,
        onSelected: (option) {
          _lastSelectedTitle = option.title.trim();
          _cancelPending();
          if (_loading && mounted) {
            setState(() => _loading = false);
          }
          widget.onSelected(option);
        },
        fieldViewBuilder: (context, fieldController, fieldFocus, _) {
          return TextFormField(
            controller: fieldController,
            focusNode: fieldFocus,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Name *',
              hintText: 'Search or enter title',
              border: const OutlineInputBorder(),
              suffixIcon: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
            ),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Enter a name' : null,
          );
        },
        optionsViewBuilder: (context, onOptionSelected, options) {
          final optionList = options.toList(growable: false);
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              color: Colors.black.withValues(alpha: 0.92),
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: primary.withValues(alpha: 0.45)),
              ),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth,
                  maxHeight: 220,
                ),
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  itemCount: optionList.length,
                  itemBuilder: (context, index) {
                    final option = optionList[index];
                    final highlighted =
                        AutocompleteHighlightedOption.of(context) == index;
                    final coverUri = option.coverImage != null
                        ? Uri.tryParse(option.coverImage!)
                        : null;
                    final hasRemoteCover =
                        coverUri != null &&
                        (coverUri.isScheme('http') ||
                            coverUri.isScheme('https'));

                    final subtitleParts = [
                      ?option.authorLabel,
                      if (option.releaseYear case final year?) year.toString(),
                    ];

                    return ListTile(
                      dense: true,
                      tileColor: highlighted
                          ? primary.withValues(alpha: 0.14)
                          : null,
                      leading: hasRemoteCover
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Image.network(
                                option.coverImage!,
                                width: 28,
                                height: 40,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            )
                          : null,
                      title: Text(
                        option.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: subtitleParts.isNotEmpty
                          ? Text(
                              subtitleParts.join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      onTap: () => onOptionSelected(option),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Temporary AniList suggestion provider
// ---------------------------------------------------------------------------

/// Temporary client-side manga suggestion lookup backed by AniList GraphQL v2.
///
/// Designed to sit behind [MangaSuggestionProvider] so it can be swapped out
/// cleanly once the app's own backend search endpoint is ready.
class AnilistMangaSuggestionProvider {
  const AnilistMangaSuggestionProvider({this.limit = 8});

  final int limit;

  static final Uri _endpoint = Uri.https('graphql.anilist.co', '');

  static const String _searchQuery = r'''
query SearchManga($search: String!, $perPage: Int!) {
  Page(page: 1, perPage: $perPage) {
    media(
      search: $search
      type: MANGA
      format_in: [MANGA, ONE_SHOT]
      sort: SEARCH_MATCH
    ) {
      title {
        english
        romaji
        native
      }
      coverImage {
        extraLarge
        large
      }
      startDate {
        year
      }
      chapters
      genres
      description(asHtml: false)
      staff(sort: RELEVANCE, perPage: 6) {
        edges {
          role
          node {
            name {
              full
            }
          }
        }
      }
    }
  }
}
''';

  Future<List<MangaSuggestion>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    try {
      final response = await http
          .post(
            _endpoint,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'query': _searchQuery,
              'variables': {'search': trimmed, 'perPage': limit},
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return const [];

      final data = decoded['data'];
      if (data is! Map<String, dynamic>) return const [];

      final page = data['Page'];
      if (page is! Map<String, dynamic>) return const [];

      final mediaList = page['media'];
      if (mediaList is! List) return const [];

      return [
        for (final item in mediaList)
          if (item is Map<String, dynamic>) ?_parseSuggestion(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  static MangaSuggestion? _parseSuggestion(Map<String, dynamic> media) {
    final titleMap = media['title'];
    final title = _pickTitle(titleMap is Map<String, dynamic> ? titleMap : null);
    if (title == null) return null;

    final coverMap = media['coverImage'];
    String? coverImage;
    if (coverMap is Map<String, dynamic>) {
      coverImage =
          _nonEmpty(coverMap['extraLarge']) ?? _nonEmpty(coverMap['large']);
    }

    final startDateMap = media['startDate'];
    final releaseYear =
        startDateMap is Map<String, dynamic> && startDateMap['year'] is int
        ? startDateMap['year'] as int
        : null;

    final chapters = media['chapters'];
    final chaptersTotal = chapters is int ? chapters : null;

    final rawDescription = media['description'];
    final description = rawDescription is String
        ? _cleanDescription(rawDescription)
        : null;

    final staffMap = media['staff'];
    final tags = _extractTags(
      staffMap is Map<String, dynamic> ? staffMap : null,
      media['genres'],
    );

    return MangaSuggestion(
      title: title,
      tags: tags,
      coverImage: coverImage,
      releaseYear: releaseYear,
      chaptersTotal: chaptersTotal,
      description: description,
    );
  }

  static String? _pickTitle(Map<String, dynamic>? titleMap) {
    if (titleMap == null) return null;
    return _nonEmpty(titleMap['english']) ??
        _nonEmpty(titleMap['romaji']) ??
        _nonEmpty(titleMap['native']);
  }

  static List<String> _extractTags(
    Map<String, dynamic>? staffMap,
    Object? rawGenres,
  ) {
    final result = <String>[];
    final seen = <String>{};

    void addUnique(String tag) {
      if (seen.add(tag.toLowerCase())) {
        result.add(tag);
      }
    }

    final edges = staffMap?['edges'];
    if (edges is List) {
      final primaryNames = <String>[];
      String? fallbackName;

      for (final edge in edges) {
        if (edge is! Map<String, dynamic>) continue;
        final node = edge['node'];
        if (node is! Map<String, dynamic>) continue;
        final nameMap = node['name'];
        if (nameMap is! Map<String, dynamic>) continue;
        final fullName = _nonEmpty(nameMap['full']);
        if (fullName == null) continue;

        fallbackName ??= fullName;

        final role = (edge['role'] as String?)?.toLowerCase() ?? '';
        if (role.contains('story') ||
            role.contains('art') ||
            role.contains('original creator')) {
          primaryNames.add(fullName);
        }
      }

      if (primaryNames.isNotEmpty) {
        for (final name in primaryNames) {
          addUnique('author:$name');
        }
      } else if (fallbackName != null) {
        addUnique('author:$fallbackName');
      }
    }

    if (rawGenres is List) {
      for (final genre in rawGenres) {
        final normalized = _nonEmpty(genre)?.toLowerCase();
        if (normalized != null) {
          addUnique(normalized);
        }
      }
    }

    return result;
  }

  static String? _cleanDescription(String raw) {
    final text = raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    return text.isEmpty ? null : text;
  }

  static String? _nonEmpty(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

// ---------------------------------------------------------------------------
// Tile background
// ---------------------------------------------------------------------------

/// Procedural manga-page panel background (`koma-wari`, halftone screentone,
/// speed lines, speech bubble, and flash sparkle) for the manga entry tile.
class _MangaTileBackground extends StatelessWidget {
  const _MangaTileBackground({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(painter: _MangaTilePainter(color: color)),
    );
  }
}

class _MangaTilePainter extends CustomPainter {
  const _MangaTilePainter({required this.color});

  final Color color;

  static const double _margin = 0.04;
  static const double _halfGutter = 0.016;

  static double _hCut(double x) => 0.48 + 0.08 * x;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(rect);

    final panels = _buildPanels(size);
    final [tl, tr, bl, br] = panels;

    _paintTopLeftHalftone(canvas, size, tl);
    _paintTopRightSpeedLines(canvas, size, tr);
    _paintBottomLeftSpeechBubble(canvas, size, bl);
    _paintBottomRightActionFlash(canvas, size, br);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.miter
      ..color = color.withValues(alpha: 0.24)
      ..isAntiAlias = true;
    for (final panel in panels) {
      canvas.drawPath(panel, borderPaint);
    }

    // Darken the bottom edge so the bottom-left tile label remains crisp.
    final scrimRect = Rect.fromLTRB(
      0,
      size.height * 0.58,
      size.width,
      size.height,
    );
    final scrimPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
      ).createShader(scrimRect);
    canvas.drawRect(scrimRect, scrimPaint);

    canvas.restore();
  }

  List<Path> _buildPanels(Size size) {
    Offset pt(double nx, double ny) => Offset(nx * size.width, ny * size.height);

    Path poly(List<Offset> points) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      return path..close();
    }

    const m = _margin;
    const hg = _halfGutter;
    const xUpperTop = 0.56;
    const xUpperMid = 0.48;
    const xLowerMid = 0.40;
    const xLowerBottom = 0.46;

    final topLeft = poly([
      pt(m, m),
      pt(xUpperTop - hg, m),
      pt(xUpperMid - hg, _hCut(xUpperMid - hg) - hg),
      pt(m, _hCut(m) - hg),
    ]);

    final topRight = poly([
      pt(xUpperTop + hg, m),
      pt(1 - m, m),
      pt(1 - m, _hCut(1 - m) - hg),
      pt(xUpperMid + hg, _hCut(xUpperMid + hg) - hg),
    ]);

    final bottomLeft = poly([
      pt(m, _hCut(m) + hg),
      pt(xLowerMid - hg, _hCut(xLowerMid - hg) + hg),
      pt(xLowerBottom - hg, 1 - m),
      pt(m, 1 - m),
    ]);

    final bottomRight = poly([
      pt(xLowerMid + hg, _hCut(xLowerMid + hg) + hg),
      pt(1 - m, _hCut(1 - m) + hg),
      pt(1 - m, 1 - m),
      pt(xLowerBottom + hg, 1 - m),
    ]);

    return [topLeft, topRight, bottomLeft, bottomRight];
  }

  void _paintTopLeftHalftone(Canvas canvas, Size size, Path panel) {
    final bounds = panel.getBounds();
    final origin = Offset(size.width * _margin, size.height * _margin);
    final maxDist = math.max(1.0, bounds.bottomRight.distanceTo(origin) * 0.88);
    final pitch = math.max(5.5, size.shortestSide * 0.038);
    final step = pitch / math.sqrt2;
    final maxRadius = pitch * 0.34;

    final dotPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: 0.18)
      ..isAntiAlias = true;

    canvas
      ..save()
      ..clipPath(panel);

    var rowIndex = 0;
    for (var y = bounds.top - step; y <= bounds.bottom + step; y += step) {
      final offsetX = rowIndex.isOdd ? step : 0.0;
      for (
        var x = bounds.left - step + offsetX;
        x <= bounds.right + step;
        x += step * 2
      ) {
        final pos = Offset(x, y);
        final t = (1.0 - pos.distanceTo(origin) / maxDist).clamp(0.0, 1.0);
        if (t <= 0.08) continue;
        canvas.drawCircle(pos, maxRadius * t, dotPaint);
      }
      rowIndex++;
    }

    canvas.restore();
  }

  void _paintTopRightSpeedLines(Canvas canvas, Size size, Path panel) {
    final focus = Offset(size.width * 0.62, size.height * 0.36);
    final rng = math.Random(42);
    final minSide = size.shortestSide;
    final outerRadius = size.longestSide;

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    canvas
      ..save()
      ..clipPath(panel);

    const rayCount = 30;
    for (var i = 0; i < rayCount; i++) {
      final angle =
          (i / rayCount) * 2 * math.pi + (rng.nextDouble() - 0.5) * 0.12;
      final innerRadius = minSide * (0.14 + rng.nextDouble() * 0.14);
      final dir = Offset(math.cos(angle), math.sin(angle));

      linePaint
        ..strokeWidth = 0.8 + rng.nextDouble() * 1.1
        ..color = color.withValues(alpha: 0.12 + rng.nextDouble() * 0.10);

      canvas.drawLine(
        focus + dir * innerRadius,
        focus + dir * outerRadius,
        linePaint,
      );
    }

    canvas.restore();
  }

  void _paintBottomLeftSpeechBubble(Canvas canvas, Size size, Path panel) {
    final w = size.width;
    final h = size.height;

    // Keep the bubble in the upper half of the bottom-left panel, clear of
    // the tile label near the bottom edge.
    final cx = w * 0.21;
    final cy = h * 0.67;
    final rx = w * 0.095;
    final ry = h * 0.075;

    final bubble = Path()
      ..addOval(
        Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      );

    // Pointed tail extending toward the lower right.
    final tail = Path()
      ..moveTo(cx + rx * 0.28, cy + ry * 0.82)
      ..lineTo(cx + rx * 0.72, cy + ry * 1.48)
      ..lineTo(cx + rx * 0.62, cy + ry * 0.66)
      ..close();

    final outline = Path.combine(PathOperation.union, bubble, tail);

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.22)
      ..isAntiAlias = true;

    final textHintPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.16)
      ..isAntiAlias = true;

    canvas
      ..save()
      ..clipPath(panel)
      ..drawPath(outline, strokePaint)
      ..drawLine(
        Offset(cx + rx * 0.24, cy - ry * 0.42),
        Offset(cx + rx * 0.24, cy + ry * 0.36),
        textHintPaint,
      )
      ..drawLine(
        Offset(cx - rx * 0.20, cy - ry * 0.30),
        Offset(cx - rx * 0.20, cy + ry * 0.44),
        textHintPaint,
      )
      ..restore();
  }

  void _paintBottomRightActionFlash(Canvas canvas, Size size, Path panel) {
    final w = size.width;
    final h = size.height;

    final motionPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.14)
      ..isAntiAlias = true;

    canvas
      ..save()
      ..clipPath(panel);

    const motionOffsets = [0.0, 0.055, 0.11, 0.165];
    for (final shift in motionOffsets) {
      canvas.drawLine(
        Offset(w * (0.48 + shift), h * 0.94),
        Offset(w * (0.78 + shift), h * 0.58),
        motionPaint,
      );
    }

    // Four-point concave manga flash sparkle.
    final center = Offset(w * 0.76, h * 0.72);
    final outer = size.shortestSide * 0.085;
    final inner = outer * 0.24;
    final flash = Path()
      ..moveTo(center.dx, center.dy - outer)
      ..quadraticBezierTo(
        center.dx + inner * 0.5,
        center.dy - inner * 0.5,
        center.dx + outer,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner * 0.5,
        center.dy + inner * 0.5,
        center.dx,
        center.dy + outer,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.5,
        center.dy + inner * 0.5,
        center.dx - outer,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.5,
        center.dy - inner * 0.5,
        center.dx,
        center.dy - outer,
      )
      ..close();

    final flashPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: 0.20)
      ..isAntiAlias = true;
    canvas
      ..drawPath(flash, flashPaint)
      ..restore();
  }

  @override
  bool shouldRepaint(_MangaTilePainter oldDelegate) =>
      oldDelegate.color != color;
}

extension on Offset {
  double distanceTo(Offset other) => (this - other).distance;
}

@PagePreview(name: 'Add manga')
Widget mangaCreationPagePreview() => CrtBackground(
  child: SafeArea(
    bottom: false,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: const MangaCreationView(),
      ),
    ),
  ),
);
