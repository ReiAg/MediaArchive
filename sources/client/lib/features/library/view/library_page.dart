import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/dev/page_preview.dart';
import 'package:media_archiver/dev/sample_media_items.dart';
import 'package:media_archiver/domain/media/media_item.dart';
import 'package:media_archiver/main.dart';
import 'package:media_archiver/widgets/crt_background.dart';
import 'package:media_archiver/widgets/media_item_card.dart';
import 'package:media_archiver/widgets/page_top_bar.dart';

/// The user's collection, and where new titles are added ("+").
class LibraryPage extends StatelessWidget {
  const LibraryPage({this.items = const [], super.key});

  /// Items to show: the stored ones in the app, sample data in previews.
  final List<MediaItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add title',
        backgroundColor: Colors.black,
        foregroundColor: primary,
        // Same phosphor outline as the navigation bar.
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: primary.withValues(alpha: 0.5)),
        ),
        onPressed: () => context.push(AppRoutes.addItem),
        child: const Icon(Icons.add),
      ),
      body: CrtBackground(
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              const PageTopBar(title: Text('Library')),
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
                          'PRESS [+] TO ADD A TITLE',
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
                  // Extra bottom room so the "+" never covers the last row.
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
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
      ),
    );
  }
}

@PagePreview(name: 'Library')
Widget libraryPagePreview() => LibraryPage(items: sampleMediaItems);

/// What a new install shows.
@PagePreview(name: 'Library · empty')
Widget libraryEmptyPagePreview() => const LibraryPage();
