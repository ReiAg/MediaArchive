import 'package:material_ui/material_ui.dart';

/// Heading bar of a tab page: sits on the page's background and scrolls away
/// with the content instead of staying pinned. Use as the first sliver of
/// the page's [CustomScrollView], inside a top [SafeArea].
class PageTopBar extends StatelessWidget {
  const PageTopBar({required this.title, super.key});

  /// Usually the page name as [Text]. The Search page puts its search bar
  /// here.
  final Widget title;

  @override
  Widget build(BuildContext context) =>
      SliverAppBar(backgroundColor: Colors.transparent, title: title);
}
