import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/data/repositories/media_repository.dart';
import 'package:media_archiver/dev/page_preview.dart';
import 'package:media_archiver/domain/media/media_item.dart';
import 'package:media_archiver/domain/media/media_type.dart';
import 'package:media_archiver/widgets/crt_background.dart';
import 'package:media_archiver/widgets/media_type_visuals.dart';

/// Form for adding a title by hand, opened from the Library's "+".
///
/// Once there's a backend, "+" is meant to open a catalog search first, with
/// this form as the "can't find it? add manually" fallback.
class AddItemPage extends StatefulWidget {
  const AddItemPage({super.key});

  @override
  State<AddItemPage> createState() => _AddItemPageState();
}

class _AddItemPageState extends State<AddItemPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _year = TextEditingController();
  final _description = TextEditingController();

  /// Books first: they're what gets recorded for now.
  MediaType _type = MediaType.book;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _year.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final repository = context.read<MediaRepository>();
    final title = _title.text.trim();
    final description = _description.text.trim();
    final year = int.tryParse(_year.text);

    setState(() => _saving = true);
    try {
      // One subclass per type; per-type fields will be added here later.
      await repository.add(
        (id, now) => switch (_type) {
          MediaType.book => Book(
            id: id,
            title: title,
            description: description.isEmpty ? null : description,
            releaseYear: year,
            createdAt: now,
            updatedAt: now,
          ),
          MediaType.movie => Movie(
            id: id,
            title: title,
            description: description.isEmpty ? null : description,
            releaseYear: year,
            createdAt: now,
            updatedAt: now,
          ),
          MediaType.show => Show(
            id: id,
            title: title,
            description: description.isEmpty ? null : description,
            releaseYear: year,
            createdAt: now,
            updatedAt: now,
          ),
          MediaType.game => Game(
            id: id,
            title: title,
            description: description.isEmpty ? null : description,
            releaseYear: year,
            createdAt: now,
            updatedAt: now,
          ),
        },
      );
      if (mounted) context.pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('[SAVE FAILED] $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('New title'),
      ),
      body: CrtBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _Label('Type', theme: theme),
                    _TypePicker(
                      selected: _type,
                      onChanged: (type) => setState(() => _type = type),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _title,
                      autofocus: true,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          (value ?? '').trim().isEmpty ? 'Enter a title' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _year,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Release year',
                        // Same placeholder the card shows for a missing year.
                        hintText: '????',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _description,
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
                      onPressed: _saving ? null : _save,
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small uppercase label above a group of fields, terminal style.
class _Label extends StatelessWidget {
  const _Label(this.text, {required this.theme});

  final String text;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: Colors.white54,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

/// One button per media type, in the type's own colour when selected.
class _TypePicker extends StatelessWidget {
  const _TypePicker({required this.selected, required this.onChanged});

  final MediaType selected;
  final ValueChanged<MediaType> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        for (final type in MediaType.values)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Semantics(
                button: true,
                selected: type == selected,
                label: type.label,
                excludeSemantics: true,
                child: Material(
                  color: type == selected
                      ? type.color.withValues(alpha: 0.12)
                      : Colors.black.withValues(alpha: 0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: type == selected ? type.color : Colors.white24,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onChanged(type),
                    child: SizedBox(
                      height: 72,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            type.icon,
                            color: type == selected
                                ? type.color
                                : Colors.white54,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            type.label.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: type == selected
                                  ? type.color
                                  : Colors.white54,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

@PagePreview(name: 'Add title')
Widget addItemPagePreview() => const AddItemPage();
