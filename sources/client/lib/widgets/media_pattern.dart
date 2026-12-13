import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A faint, tiled doodle pattern of retro media: controllers, discs,
/// cassettes, floppies, VHS tapes, vinyl records, and game cartridges.
///
/// Designed to be used as the `pattern` layer of `CrtBackground`, so it sits
/// beneath the scanlines and vignette.
class MediaPattern extends StatelessWidget {
  const MediaPattern({
    super.key,
    this.cellSize = 84,
    this.iconSize = 30,
    this.opacity = 0.10,
    this.seed = 1337,
  });

  /// Distance between icon centers in logical pixels.
  final double cellSize;

  /// Base icon size in logical pixels (varied slightly per icon).
  final double iconSize;

  /// Alpha applied to the pattern colors.
  final double opacity;

  /// Seed for the deterministic layout, so the pattern is stable across builds.
  final int seed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _MediaPatternPainter(
            colors: [
              colorScheme.primary,
              colorScheme.tertiary,
              colorScheme.secondary,
            ],
            cellSize: cellSize,
            iconSize: iconSize,
            opacity: opacity,
            seed: seed,
          ),
        ),
      ),
    );
  }
}

typedef _IconDrawer = void Function(Canvas canvas, Paint paint, double s);

class _MediaPatternPainter extends CustomPainter {
  _MediaPatternPainter({
    required this.colors,
    required this.cellSize,
    required this.iconSize,
    required this.opacity,
    required this.seed,
  });

  final List<Color> colors;
  final double cellSize;
  final double iconSize;
  final double opacity;
  final int seed;

  static const List<_IconDrawer> _icons = [
    _drawGamepad,
    _drawDisc,
    _drawCassette,
    _drawFloppy,
    _drawVhs,
    _drawVinyl,
    _drawCartridge,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rows = (size.height / cellSize).ceil() + 2;
    final cols = (size.width / cellSize).ceil() + 2;

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    for (var row = -1; row < rows; row++) {
      // Stagger every other row by half a cell for a less grid-like look.
      final xShift = row.isOdd ? cellSize / 2 : 0.0;
      for (var col = -1; col < cols; col++) {
        final rng = math.Random(_hash(row, col));
        final center = Offset(
          col * cellSize + xShift + (rng.nextDouble() - 0.5) * cellSize * 0.2,
          row * cellSize + (rng.nextDouble() - 0.5) * cellSize * 0.2,
        );

        // Neighbouring cells avoid repeating the same icon on the same row.
        final iconIndex =
            (rng.nextInt(_icons.length) + col * 3 + row) % _icons.length;
        final color = colors[rng.nextInt(colors.length)];
        final rotation = (rng.nextDouble() - 0.5) * 0.7; // ±20°
        final scale = 0.85 + rng.nextDouble() * 0.3;

        stroke.color = color.withValues(alpha: opacity);

        canvas
          ..save()
          ..translate(center.dx, center.dy)
          ..rotate(rotation);
        _icons[iconIndex](canvas, stroke, iconSize * scale);
        canvas.restore();

        // Occasional sparkle tucked between icons.
        if (rng.nextDouble() < 0.4) {
          final sparkleCenter =
              center +
              Offset(cellSize * 0.5, cellSize * 0.5) +
              Offset(
                (rng.nextDouble() - 0.5) * cellSize * 0.25,
                (rng.nextDouble() - 0.5) * cellSize * 0.25,
              );
          stroke.color = color.withValues(alpha: opacity * 0.9);
          _drawSparkle(
            canvas,
            stroke,
            sparkleCenter,
            3 + rng.nextDouble() * 2.5,
            dot: rng.nextBool(),
          );
        }
      }
    }
  }

  int _hash(int row, int col) {
    var h = seed ^ (row * 73856093) ^ (col * 19349663);
    h = (h ^ (h >> 13)) * 0x5bd1e995;
    return (h ^ (h >> 15)) & 0x7fffffff;
  }

  @override
  bool shouldRepaint(_MediaPatternPainter oldDelegate) {
    return oldDelegate.cellSize != cellSize ||
        oldDelegate.iconSize != iconSize ||
        oldDelegate.opacity != opacity ||
        oldDelegate.seed != seed ||
        !_listEquals(oldDelegate.colors, colors);
  }

  static bool _listEquals(List<Color> a, List<Color> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

// ---------------------------------------------------------------------------
// Icon drawers. Each draws centered on the origin, roughly `s` wide.
// ---------------------------------------------------------------------------

Paint _fillFrom(Paint stroke) => Paint()
  ..style = PaintingStyle.fill
  ..color = stroke.color
  ..isAntiAlias = true;

void _drawGamepad(Canvas canvas, Paint paint, double s) {
  final w = s / 2;
  final h = s * 0.3;

  final body = Path()
    ..moveTo(-w * 0.55, -h)
    ..lineTo(w * 0.55, -h)
    ..cubicTo(w * 0.95, -h, w, -h * 0.3, w, h * 0.3)
    ..cubicTo(w, h * 0.95, w * 0.75, h * 1.1, w * 0.6, h * 0.8)
    ..lineTo(w * 0.38, h * 0.4)
    ..lineTo(-w * 0.38, h * 0.4)
    ..lineTo(-w * 0.6, h * 0.8)
    ..cubicTo(-w * 0.75, h * 1.1, -w, h * 0.95, -w, h * 0.3)
    ..cubicTo(-w, -h * 0.3, -w * 0.95, -h, -w * 0.55, -h)
    ..close();
  canvas.drawPath(body, paint);

  // D-pad.
  final dpad = Offset(-w * 0.52, -h * 0.15);
  final arm = s * 0.09;
  canvas
    ..drawLine(dpad.translate(-arm, 0), dpad.translate(arm, 0), paint)
    ..drawLine(dpad.translate(0, -arm), dpad.translate(0, arm), paint);

  // Face buttons.
  final fill = _fillFrom(paint);
  final r = s * 0.045;
  canvas
    ..drawCircle(Offset(w * 0.4, -h * 0.05), r, fill)
    ..drawCircle(Offset(w * 0.62, -h * 0.45), r, fill);
}

void _drawDisc(Canvas canvas, Paint paint, double s) {
  canvas
    ..drawCircle(Offset.zero, s * 0.44, paint)
    ..drawCircle(Offset.zero, s * 0.13, paint)
    ..drawCircle(Offset.zero, s * 0.04, paint);

  // Light glint across the data surface.
  final glint = Rect.fromCircle(center: Offset.zero, radius: s * 0.3);
  canvas.drawArc(glint, -2.5, 0.9, false, paint);
}

void _drawCassette(Canvas canvas, Paint paint, double s) {
  final shell = RRect.fromRectAndRadius(
    Rect.fromCenter(center: Offset.zero, width: s, height: s * 0.64),
    Radius.circular(s * 0.06),
  );
  canvas.drawRRect(shell, paint);

  // Label area.
  final label = RRect.fromRectAndRadius(
    Rect.fromLTRB(-s * 0.38, -s * 0.23, s * 0.38, s * 0.08),
    Radius.circular(s * 0.03),
  );
  canvas.drawRRect(label, paint);

  // Reels and tape window.
  canvas
    ..drawCircle(Offset(-s * 0.18, -s * 0.075), s * 0.065, paint)
    ..drawCircle(Offset(s * 0.18, -s * 0.075), s * 0.065, paint)
    ..drawLine(Offset(-s * 0.08, -s * 0.13), Offset(s * 0.08, -s * 0.13), paint)
    ..drawLine(
      Offset(-s * 0.08, -s * 0.02),
      Offset(s * 0.08, -s * 0.02),
      paint,
    );

  // Bottom head-access trapezoid.
  final bottom = Path()
    ..moveTo(-s * 0.3, s * 0.32)
    ..lineTo(-s * 0.24, s * 0.17)
    ..lineTo(s * 0.24, s * 0.17)
    ..lineTo(s * 0.3, s * 0.32);
  canvas.drawPath(bottom, paint);
}

void _drawFloppy(Canvas canvas, Paint paint, double s) {
  final half = s * 0.4;
  final notch = s * 0.12;

  final body = Path()
    ..moveTo(-half, -half)
    ..lineTo(half - notch, -half)
    ..lineTo(half, -half + notch)
    ..lineTo(half, half)
    ..lineTo(-half, half)
    ..close();
  canvas.drawPath(body, paint);

  // Metal shutter with slot.
  canvas
    ..drawRect(Rect.fromLTRB(-s * 0.2, -half, s * 0.2, -s * 0.12), paint)
    ..drawRect(
      Rect.fromLTRB(s * 0.06, -s * 0.34, s * 0.13, -s * 0.18),
      _fillFrom(paint),
    );

  // Label.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(-s * 0.28, s * 0.02, s * 0.28, half),
      Radius.circular(s * 0.03),
    ),
    paint,
  );
}

void _drawVhs(Canvas canvas, Paint paint, double s) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s * 1.05, height: s * 0.58),
      Radius.circular(s * 0.04),
    ),
    paint,
  );

  // Spine label strip.
  canvas.drawLine(
    Offset(-s * 0.44, -s * 0.19),
    Offset(s * 0.44, -s * 0.19),
    paint,
  );

  // Window with two reels.
  canvas
    ..drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(-s * 0.3, -s * 0.1, s * 0.3, s * 0.15),
        Radius.circular(s * 0.03),
      ),
      paint,
    )
    ..drawCircle(Offset(-s * 0.15, s * 0.025), s * 0.07, paint)
    ..drawCircle(Offset(s * 0.15, s * 0.025), s * 0.07, paint);
}

void _drawVinyl(Canvas canvas, Paint paint, double s) {
  canvas.drawCircle(Offset.zero, s * 0.46, paint);

  // Grooves, slightly thinner than the outline.
  final groove = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = paint.strokeWidth * 0.6
    ..color = paint.color
    ..isAntiAlias = true;
  canvas
    ..drawCircle(Offset.zero, s * 0.37, groove)
    ..drawCircle(Offset.zero, s * 0.29, groove);

  // Solid center label with a spindle hole cut out.
  final label = Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: s * 0.15))
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: s * 0.035));
  canvas.drawPath(label, _fillFrom(paint));
}

void _drawCartridge(Canvas canvas, Paint paint, double s) {
  final w = s * 0.36;
  final h = s * 0.44;

  final shell = Path()
    ..moveTo(-w, -h)
    ..lineTo(w, -h)
    ..lineTo(w, h * 0.72)
    ..lineTo(w * 0.72, h)
    ..lineTo(-w * 0.72, h)
    ..lineTo(-w, h * 0.72)
    ..close();
  canvas.drawPath(shell, paint);

  // Label.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(-w * 0.68, -h * 0.72, w * 0.68, h * 0.22),
      Radius.circular(s * 0.03),
    ),
    paint,
  );

  // Grip ridges.
  for (final y in [h * 0.48, h * 0.7]) {
    canvas.drawLine(Offset(-w * 0.42, y), Offset(w * 0.42, y), paint);
  }
}

void _drawSparkle(
  Canvas canvas,
  Paint paint,
  Offset center,
  double r, {
  required bool dot,
}) {
  if (dot) {
    canvas.drawCircle(center, r * 0.35, _fillFrom(paint));
    return;
  }
  canvas
    ..drawLine(center.translate(-r, 0), center.translate(r, 0), paint)
    ..drawLine(center.translate(0, -r), center.translate(0, r), paint);
}
