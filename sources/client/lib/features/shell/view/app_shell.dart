import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/widgets/app_logo.dart';

/// Frame around the main tabs: the current tab's page plus the navigation.
/// Narrow screens (phones in portrait) get a bar at the bottom; from
/// [railBreakpoint] up (phone landscape, foldables, tablets) a rail on the
/// side, so the page keeps the full height.
///
/// Knows nothing about routing: the router (`main.dart`) passes in the
/// current tab and reacts to taps, so previews can show it on its own.
class AppShell extends StatelessWidget {
  const AppShell({
    required this.currentIndex,
    required this.onTabSelected,
    required this.child,
    super.key,
  });

  /// Index into [_tabs] of the tab being shown.
  final int currentIndex;

  /// Called with a tab's index when it's tapped, including the current one.
  final ValueChanged<int> onTabSelected;

  /// The current tab's page.
  final Widget child;

  /// Width from which the navigation moves from the bottom to the side:
  /// Material's boundary between compact and medium window sizes.
  static const double railBreakpoint = 600;

  /// Whether the shell already shows the logo (as the Home tab icon in the
  /// rail when wide), so the page shouldn't show its own. False in portrait
  /// layout (where `HomePage` keeps its upper logo) and outside a shell, e.g.
  /// in a page's own preview.
  static bool showsLogo(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ShellScope>()?.showsLogo ??
      false;

  /// In branch order (see the shell route in `main.dart`).
  static const List<({_TabIcon icon, String label})> _tabs = [
    (icon: _LogoTabIcon(), label: 'Home'),
    (icon: _MaterialTabIcon(Icons.search, Icons.search), label: 'Search'),
    (
      icon: _MaterialTabIcon(
        Icons.collections_bookmark_outlined,
        Icons.collections_bookmark,
      ),
      label: 'Library',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // Uses the space actually given rather than the window size, so
    // previews at a fixed size pick the right layout too.
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= railBreakpoint;
        final tabs = [
          for (final (index, tab) in _tabs.indexed)
            _TerminalTab(
              icon: tab.icon,
              logoSize: wide ? 28 : 20,
              label: tab.label,
              selected: index == currentIndex,
              onTap: () => onTabSelected(index),
            ),
        ];

        return Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                _TabPanel(
                  rail: true,
                  child: SizedBox(
                    width: 96,
                    child: Column(
                      children: [
                        for (final tab in tabs)
                          SizedBox(height: 72, child: tab),
                      ],
                    ),
                  ),
                ),
              // Last in the row in both layouts, so the page keeps its state
              // (scroll position etc.) when the phone rotates.
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  // The rail already keeps clear of a notch on that side.
                  removeLeft: wide,
                  // Some page backgrounds (e.g. `MediaPattern`) draw past
                  // their edges; keep that off the rail.
                  child: _ShellScope(
                    showsLogo: wide,
                    child: ClipRect(child: child),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : _TabPanel(
                  rail: false,
                  child: SizedBox(
                    height: 60,
                    child: Row(
                      children: [for (final tab in tabs) Expanded(child: tab)],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

/// Tells the page what the shell around it already shows. See
/// [AppShell.showsLogo].
class _ShellScope extends InheritedWidget {
  const _ShellScope({required this.showsLogo, required super.child});

  final bool showsLogo;

  @override
  bool updateShouldNotify(_ShellScope oldWidget) =>
      showsLogo != oldWidget.showsLogo;
}

/// Terminal-style panel holding the tabs: black, with a glowing phosphor
/// line along the edge that faces the page (top for the bottom bar, right
/// for the rail).
class _TabPanel extends StatelessWidget {
  const _TabPanel({required this.rail, required this.child});

  final bool rail;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final line = BorderSide(color: primary.withValues(alpha: 0.5));

    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(color: primary.withValues(alpha: 0.25), blurRadius: 12),
        ],
      ),
      child: Material(
        color: Colors.black,
        shape: rail ? Border(right: line) : Border(top: line),
        // Clear of system bars and notches, except on the page side.
        child: SafeArea(top: rail, right: !rail, child: child),
      ),
    );
  }
}

sealed class _TabIcon {
  const _TabIcon();
}

final class _LogoTabIcon extends _TabIcon {
  const _LogoTabIcon();
}

final class _MaterialTabIcon extends _TabIcon {
  const _MaterialTabIcon(this.icon, this.selectedIcon);

  final IconData icon;
  final IconData selectedIcon;
}

/// One tab: icon over an uppercase label. The selected tab glows and its
/// label is bracketed, like `[HOME]`.
class _TerminalTab extends StatelessWidget {
  const _TerminalTab({
    required this.icon,
    required this.logoSize,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final _TabIcon icon;
  final double logoSize;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final color = selected ? primary : Colors.white38;
    final glow = selected
        ? [Shadow(color: primary.withValues(alpha: 0.7), blurRadius: 8)]
        : null;
    final style = theme.textTheme.labelMedium?.copyWith(
      color: color,
      letterSpacing: 1.5,
      shadows: glow,
    );
    // Brackets always take up their space (just invisible when not
    // selected), so labels don't shift when the selection moves.
    final bracketStyle = selected
        ? style
        : style?.copyWith(color: Colors.transparent);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        // Phosphor-tinted press feedback instead of the default grey.
        splashColor: primary.withValues(alpha: 0.15),
        highlightColor: primary.withValues(alpha: 0.08),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            switch (icon) {
              _LogoTabIcon() => Opacity(
                opacity: selected ? 1 : 0.38,
                child: AppLogo(size: logoSize),
              ),
              _MaterialTabIcon(:final icon, :final selectedIcon) => Icon(
                selected ? selectedIcon : icon,
                size: 20,
                color: color,
                shadows: glow,
              ),
            },
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '[', style: bracketStyle),
                  TextSpan(text: label.toUpperCase(), style: style),
                  TextSpan(text: ']', style: bracketStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
