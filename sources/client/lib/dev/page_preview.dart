import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/main.dart';

/// Shows a page in the IDE's Widget Preview panel once per screen size, with
/// the app theme, like Android Studio's `@PreviewScreenSizes`. Use instead of
/// `@Preview` on page preview functions.
final class PagePreview extends MultiPreview {
  const PagePreview({required this.name, this.groupBySize = false});

  final String name;

  /// By default all sizes of one page share a group (one page, every size:
  /// for a page's own file). With `true`, previews are grouped by size
  /// instead, so all pages at one size sit side by side (for an overview
  /// like `main.dart`).
  final bool groupBySize;

  /// Android Studio's reference devices, in logical pixels (dp). No desktop:
  /// the layout only changes at `AppShell.railBreakpoint`, so a desktop
  /// preview would look like the tablet one with more empty space.
  static const screenSizes = [
    (label: 'Phone', size: Size(411, 891)),
    (label: 'Phone landscape', size: Size(891, 411)),
    (label: 'Foldable', size: Size(673, 841)),
    (label: 'Tablet', size: Size(1280, 800)),
  ];

  // A getter, not a const list: the previewer builds the annotation at
  // runtime, where previews may be built from [name].
  @override
  List<Preview> get previews => [
    for (final (:label, :size) in screenSizes)
      _preview(
        sizeName: '$label · ${size.width.toInt()}×${size.height.toInt()}',
        size: size,
      ),
  ];

  Preview _preview({required String sizeName, required Size size}) => Preview(
    group: groupBySize ? sizeName : name,
    name: groupBySize ? name : sizeName,
    size: size,
    wrapper: pagePreviewWrapper,
  );
}

/// App theme, `material_ui` localizations (the IDE previewer host only
/// provides `flutter/material.dart`'s), [ScaffoldMessenger], and the
/// [Scaffold] that the app shell gives tab pages. Clipped like a real screen:
/// some backgrounds (e.g. `MediaPattern`) draw past their edges and would
/// spill over the previewer otherwise.
Widget pagePreviewWrapper(Widget child) => Localizations(
  locale: const Locale('en', 'US'),
  delegates: GlobalMaterialLocalizations.delegates,
  child: Theme(
    data: MediaArchiverApp.theme,
    child: ScaffoldMessenger(
      child: ClipRect(child: Scaffold(body: child)),
    ),
  ),
);
