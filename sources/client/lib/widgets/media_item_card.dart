import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/dev/sample_media_items.dart';
import 'package:media_archiver/domain/media/media_item.dart';
import 'package:media_archiver/domain/media/media_type.dart';
import 'package:media_archiver/main.dart';
import 'package:media_archiver/widgets/crt_background.dart';
import 'package:media_archiver/widgets/media_type_visuals.dart';

/// Base card for any [MediaItem]: cover, title, type, release year and
/// description.
///
/// Fixed layout, so text sits in the same place on every card:
/// - the cover fills the whole [width] x [height] card;
/// - the type icon and year share one badge in the cover's top-left corner;
/// - the info panel at the bottom always has the same height, with room for
///   2 title lines and 3 description lines whether or not they're used.
///
/// Missing data shows a dimmed placeholder instead of leaving a gap: `????`
/// for the year, `[NO DESCRIPTION]` for the description, and a blank CRT
/// screen reading `[NO COVER]` (no cover set) or `[NO SIGNAL]` (cover failed
/// to load) for the cover.
///
/// Text that doesn't fit is cut off with an ellipsis.
class MediaItemCard extends StatelessWidget {
  const MediaItemCard({super.key, required this.item, this.onTap});

  final MediaItem item;
  final VoidCallback? onTap;

  static const double width = 180;
  static const double height = 300;

  static const int _titleLines = 2;
  static const int _descriptionLines = 3;

  /// Height of the fade from the cover into the info backdrop.
  static const double _fadeHeight = 28;

  static final Color _backdrop = Colors.black.withValues(alpha: 0.85);

  /// How far the info backdrop reaches past the card's sides and bottom.
  /// The card's clip trims it, so no sliver of cover shows at the edge.
  static const double _bleed = 1;

  /// Dimmed colour for placeholders of missing data (`????`,
  /// `[NO DESCRIPTION]`), in the style of a terminal readout.
  static const Color _missingColor = Colors.white38;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final year = item.releaseYear;
    final description = item.description ?? '';
    final hasDescription = description.trim().isNotEmpty;

    return SizedBox(
      width: width,
      height: height,
      child: Card(
        // Clip the finished card once. With plain antiAlias the cover and the
        // darkening are each clipped on their own, and the cover bleeds
        // through as a bright line along the rounded edge.
        clipBehavior: Clip.antiAliasWithSaveLayer,
        child: Stack(
          fit: StackFit.expand,
          // Let the backdrop bleed past the edges; the card clips it.
          clipBehavior: Clip.none,
          children: [
            _Cover(item: item),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _TypeBadge(type: item.type, year: year),
              ),
            ),
            Positioned(
              left: -_bleed,
              right: -_bleed,
              bottom: -_bleed,
              child: CustomPaint(
                painter: _BackdropPainter(
                  color: _backdrop,
                  fadeHeight: _fadeHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    12 + _bleed,
                    _fadeHeight,
                    12 + _bleed,
                    12 + _bleed,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ReservedLines(
                        item.title,
                        lines: _titleLines,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      // Tags go here later, as a single row of chips.
                      const SizedBox(height: 6),
                      _ReservedLines(
                        hasDescription ? description : '[NO DESCRIPTION]',
                        lines: _descriptionLines,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: hasDescription
                              ? Colors.white70
                              : _missingColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // On top so the ripple shows over the cover image.
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap),
            ),
          ],
        ),
      ),
    );
  }
}

/// Text that always takes the height of [lines] lines, top-aligned, so
/// whatever follows it stays put. Longer text is cut off with an ellipsis.
/// Paints the info backdrop as one shape: clear at the top, fading to
/// [color] over [fadeHeight], solid below (the gradient keeps its last colour
/// past its end). A fade box stacked on a solid box would leave a thin line
/// of cover showing where they meet.
class _BackdropPainter extends CustomPainter {
  const _BackdropPainter({required this.color, required this.fadeHeight});

  final Color color;
  final double fadeHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(0, fadeHeight), [
        color.withValues(alpha: 0),
        color,
      ]);
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.fadeHeight != fadeHeight;
}

class _ReservedLines extends StatelessWidget {
  const _ReservedLines(this.text, {required this.lines, this.style});

  final String text;
  final int lines;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
    final textScaler = MediaQuery.textScalerOf(context);
    // Measured rather than computed from the font size, so it matches the
    // real line height of the font.
    final height = (TextPainter(
      text: TextSpan(
        text: List.filled(lines, ' ').join('\n'),
        style: effectiveStyle,
      ),
      textDirection: Directionality.of(context),
      textScaler: textScaler,
    )..layout()).height;

    return SizedBox(
      height: height,
      child: Align(
        alignment: Alignment.topLeft,
        child: Text(
          text,
          style: effectiveStyle,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.item});

  final MediaItem item;

  @override
  Widget build(BuildContext context) {
    final source = item.coverImage;
    if (source == null || source.isEmpty) {
      return _PlaceholderCover(type: item.type, label: '[NO COVER]');
    }

    Widget errorBuilder(BuildContext _, Object _, StackTrace? _) =>
        _PlaceholderCover(type: item.type, label: '[NO SIGNAL]');

    final uri = Uri.tryParse(source);
    final isRemote =
        uri != null && (uri.isScheme('http') || uri.isScheme('https'));

    return isRemote
        ? Image.network(
            source,
            fit: BoxFit.cover,
            errorBuilder: errorBuilder,
            semanticLabel: item.title,
          )
        : Image.file(
            File(source),
            fit: BoxFit.cover,
            errorBuilder: errorBuilder,
            semanticLabel: item.title,
          );
  }
}

/// Media type icon and release year on one dark pill, readable on any
/// cover: `📖 1965`, or `📖 ????` when the year is unknown. The type name is
/// only the icon's semantic label, for screen readers.
class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.type, this.year});

  final MediaType type;
  final int? year;

  @override
  Widget build(BuildContext context) {
    final year = this.year;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              type.icon,
              size: 12,
              color: type.color,
              semanticLabel: type.label,
            ),
            const SizedBox(width: 6),
            Text(
              year == null ? '????' : '$year',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: year == null
                    ? MediaItemCard._missingColor
                    : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cover stand-in styled as a blank CRT screen: scanlines, phosphor glow,
/// the type's icon and a bracketed status [label].
class _PlaceholderCover extends StatelessWidget {
  const _PlaceholderCover({required this.type, required this.label});

  final MediaType type;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phosphor = theme.colorScheme.primary;

    return CrtBackground(
      // Centred in the part of the cover above the info panel.
      child: Align(
        alignment: const Alignment(0, -0.45),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(type.icon, size: 40, color: phosphor.withValues(alpha: 0.4)),
            const SizedBox(height: 8),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: phosphor.withValues(alpha: 0.75),
                letterSpacing: 1.5,
                shadows: [
                  Shadow(color: phosphor.withValues(alpha: 0.6), blurRadius: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widget previews (Flutter Widget Preview panel in the IDE).
// ---------------------------------------------------------------------------

/// Applies the app theme.
Widget mediaItemCardPreviewWrapper(Widget child) => Theme(
  data: MediaArchiverApp.theme,
  child: Center(child: child),
);

@Preview(
  group: 'MediaItemCard',
  name: 'With cover',
  wrapper: mediaItemCardPreviewWrapper,
)
Widget mediaItemCardWithCoverPreview() =>
    MediaItemCard(item: sampleMediaItems[0]);

@Preview(
  group: 'MediaItemCard',
  name: 'No cover',
  wrapper: mediaItemCardPreviewWrapper,
)
Widget mediaItemCardNoCoverPreview() =>
    MediaItemCard(item: sampleMediaItems[1]);

@Preview(
  group: 'MediaItemCard',
  name: 'Broken cover',
  wrapper: mediaItemCardPreviewWrapper,
)
Widget mediaItemCardBrokenCoverPreview() =>
    MediaItemCard(item: sampleMediaItems[2]);

@Preview(
  group: 'MediaItemCard',
  name: 'Long text',
  wrapper: mediaItemCardPreviewWrapper,
)
Widget mediaItemCardLongTextPreview() =>
    MediaItemCard(item: sampleMediaItems[3]);

@Preview(
  group: 'MediaItemCard',
  name: 'Title only',
  wrapper: mediaItemCardPreviewWrapper,
)
Widget mediaItemCardTitleOnlyPreview() =>
    MediaItemCard(item: sampleMediaItems[4]);
