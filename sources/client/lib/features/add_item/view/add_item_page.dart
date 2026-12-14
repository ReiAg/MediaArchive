import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/dev/page_preview.dart';
import 'package:media_archiver/features/add_item/creators/entry_creator.dart';
import 'package:media_archiver/features/add_item/creators/implementations/manga_creator.dart';
import 'package:media_archiver/widgets/crt_background.dart';

/// Step-by-step flow for adding an entry, opened from the Library's "Add entry".
class AddItemPage extends StatefulWidget {
  const AddItemPage({this.registry, super.key});

  /// Optional override for the creator registry; defaults to the one provided
  /// in the widget tree.
  final EntryCreatorRegistry? registry;

  @override
  State<AddItemPage> createState() => _AddItemPageState();
}

class _AddItemPageState extends State<AddItemPage> {
  EntryCreatorService? _selectedCreator;

  void _backToTypeSelection() => setState(() => _selectedCreator = null);

  @override
  Widget build(BuildContext context) {
    final selected = _selectedCreator;
    final creators =
        (widget.registry ?? context.read<EntryCreatorRegistry>()).getAll();
    final titleText = selected?.getEntryType().label ?? 'Select media type';

    return PopScope(
      canPop: selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && selected != null) {
          _backToTypeSelection();
        }
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          leading: selected != null
              ? BackButton(onPressed: _backToTypeSelection)
              : null,
          title: Text(titleText),
        ),
        body: CrtBackground(
          child: SafeArea(
            bottom: false,
            child: selected == null
                ? _TypeSelectionStep(
                    creators: creators,
                    onSelected: (creator) =>
                        setState(() => _selectedCreator = creator),
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: selected.buildCreationWidget(context),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Step 1: pick a user-facing media type.
class _TypeSelectionStep extends StatelessWidget {
  const _TypeSelectionStep({
    required this.creators,
    required this.onSelected,
  });

  final List<EntryCreatorService> creators;
  final ValueChanged<EntryCreatorService> onSelected;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisSpacing: 0,
        crossAxisSpacing: 0,
        childAspectRatio: 1,
      ),
      itemCount: creators.length,
      itemBuilder: (context, index) {
        final creator = creators[index];
        return _EntryTypeCard(
          creator: creator,
          onTap: () => onSelected(creator),
        );
      },
    );
  }
}

/// Sharp-cornered Windows-style panel representing a registered
/// [EntryCreatorService].
class _EntryTypeCard extends StatelessWidget {
  const _EntryTypeCard({required this.creator, required this.onTap});

  final EntryCreatorService creator;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entryType = creator.getEntryType();
    final accent = entryType.color;

    return Material(
      color: Color.alphaBlend(
        accent.withValues(alpha: 0.14),
        Colors.black.withValues(alpha: 0.72),
      ),
      // shape: Border.all(color: accent.withValues(alpha: 0.45)),
      shape: Border(),

      child: InkWell(
        onTap: onTap,
        splashColor: accent.withValues(alpha: 0.15),
        highlightColor: accent.withValues(alpha: 0.08),
        child: Stack(
          children: [
            if (entryType.background case final background?)
              Positioned.fill(child: IgnorePointer(child: background))
            else
              Align(
                alignment: const Alignment(0, -0.18),
                child: Icon(
                  entryType.icon,
                  color: accent,
                  size: 44,
                  shadows: [
                    Shadow(
                      color: accent.withValues(alpha: 0.55),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: Text(
                entryType.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

@PagePreview(name: 'Add entry')
Widget addItemPagePreview() => RepositoryProvider(
  create: (_) => EntryCreatorRegistry(const [MangaEntryCreatorService()]),
  child: const AddItemPage(),
);
