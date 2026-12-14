import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/dev/page_preview.dart';
import 'package:media_archiver/dev/sample_media_items.dart';
import 'package:media_archiver/domain/media/media_item.dart';
import 'package:media_archiver/features/shell/view/app_shell.dart';
import 'package:media_archiver/main.dart';
import 'package:media_archiver/widgets/crt_background.dart';
import 'package:media_archiver/widgets/media_item_card.dart';
import 'package:media_archiver/widgets/page_top_bar.dart';

/// The user's collection, and where new entries and collections are created.
class LibraryPage extends StatelessWidget {
  const LibraryPage({this.items = const [], super.key});

  /// Items to show: the stored ones in the app, sample data in previews.
  final List<MediaItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return CrtBackground(
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            const PageTopBar(title: Text('Library')),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              sliver: SliverToBoxAdapter(
                child: _LibraryActions(
                  onAddEntry: () => context.push(AppRoutes.addItem),
                  onCreateCollection: () {},
                ),
              ),
            ),
            if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '[LIBRARY EMPTY]',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: primary.withValues(alpha: 0.75),
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'PRESS [ADD ENTRY] TO ADD A TITLE',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white38,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                sliver: SliverToBoxAdapter(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final item in items) MediaItemCard(item: item),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Primary actions for the Library header: rounded-rectangular two-line
/// buttons with left icons on portrait, intrinsic-width buttons on desktop.
class _LibraryActions extends StatelessWidget {
  const _LibraryActions({
    required this.onAddEntry,
    required this.onCreateCollection,
  });

  final VoidCallback onAddEntry;
  final VoidCallback onCreateCollection;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < AppShell.railBreakpoint;
        if (narrow) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _PortraitActionButton(
                    label: 'Add entry',
                    icon: Icons.add,
                    primary: true,
                    onTap: onAddEntry,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PortraitActionButton(
                    label: 'Create collection',
                    icon: Icons.create_new_folder_outlined,
                    primary: false,
                    onTap: onCreateCollection,
                  ),
                ),
              ],
            ),
          );
        }

        return Row(
          children: [
            FilledButton(
              onPressed: onAddEntry,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              child: const Text(
                'Add entry',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: onCreateCollection,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              child: const Text(
                'Create collection',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// CRT-styled rounded-rectangular button for portrait Library actions:
/// left icon beside up to two lines of label text.
class _PortraitActionButton extends StatelessWidget {
  const _PortraitActionButton({
    required this.label,
    required this.icon,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final foregroundColor =
        primary ? primaryColor : Colors.white.withValues(alpha: 0.87);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: primary
            ? [
                BoxShadow(
                  color: primaryColor.withValues(alpha: 0.14),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      child: Material(
        color: primary
            ? primaryColor.withValues(alpha: 0.14)
            : Colors.black.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: primaryColor.withValues(alpha: primary ? 0.55 : 0.3),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: primaryColor.withValues(alpha: 0.15),
          highlightColor: primaryColor.withValues(alpha: 0.08),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: primary ? primaryColor : Colors.white70,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: foregroundColor,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

@PagePreview(name: 'Library')
Widget libraryPagePreview() => LibraryPage(items: sampleMediaItems);

/// What a new install shows.
@PagePreview(name: 'Library · empty')
Widget libraryEmptyPagePreview() => const LibraryPage();
