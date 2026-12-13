import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/dev/page_preview.dart';
import 'package:media_archiver/widgets/crt_background.dart';
import 'package:media_archiver/widgets/page_top_bar.dart';

/// Placeholder until the search tab is built. The search bar is its heading.
class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CrtBackground(
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            const PageTopBar(title: _SearchBar()),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  '[SEARCH: NOT BUILT YET]',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary.withValues(alpha: 0.75),
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Terminal-style search field: dark, with a thin phosphor outline that
/// brightens on focus. Typing does nothing yet.
class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    OutlineInputBorder outline(double alpha) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: primary.withValues(alpha: alpha)),
    );

    return TextField(
      textInputAction: TextInputAction.search,
      style: theme.textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: 'Search the archive',
        hintStyle: theme.textTheme.bodyMedium?.copyWith(color: Colors.white38),
        prefixIcon: Icon(Icons.search, color: primary),
        isDense: true,
        filled: true,
        fillColor: Colors.black.withValues(alpha: 0.6),
        enabledBorder: outline(0.3),
        focusedBorder: outline(0.8),
      ),
    );
  }
}

@PagePreview(name: 'Search')
Widget searchPagePreview() => const SearchPage();
