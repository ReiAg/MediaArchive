import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/dev/page_preview.dart';
import 'package:media_archiver/dev/sample_media_items.dart';
import 'package:media_archiver/domain/media/media_item.dart';
import 'package:media_archiver/features/shell/view/app_shell.dart';
import 'package:media_archiver/widgets/app_logo.dart';
import 'package:media_archiver/widgets/crt_background.dart';
import 'package:media_archiver/widgets/media_item_card.dart';
import 'package:media_archiver/widgets/media_pattern.dart';
import 'package:media_archiver/widgets/page_top_bar.dart';

/// Main home screen of the application.
class HomePage extends StatelessWidget {
  const HomePage({this.items = const [], super.key});

  /// Items to show. The app has none until they're stored in the database;
  /// previews pass sample data.
  final List<MediaItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CrtBackground(
      pattern: const MediaPattern(),
      // Keeps scrolled content out from under the status bar icons.
      // The bottom inset is already handled by the navigation bar.
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            PageTopBar(
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // In the side rail instead, when there is one.
                  if (!AppShell.showsLogo(context)) ...[
                    const AppLogo(),
                    const SizedBox(width: 12),
                  ],
                  const Text('Media Archive'),
                ],
              ),
            ),
            if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    '[ARCHIVE EMPTY]',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary.withValues(alpha: 0.75),
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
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

@PagePreview(name: 'Home')
Widget homePagePreview() => HomePage(items: sampleMediaItems);

/// What the app shows until items are stored.
@PagePreview(name: 'Home · empty')
Widget homeEmptyPagePreview() => const HomePage();
