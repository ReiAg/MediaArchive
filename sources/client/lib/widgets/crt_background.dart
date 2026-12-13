import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Wraps [child] with a subtle CRT scanline, phosphor glow, and vignette background.
///
/// Set [animate] to `true` to enable the subtle phosphor pulse and refresh sweep.
/// An optional [pattern] is layered between the base glow and the scanlines,
/// so it reads as if it were drawn on the CRT screen.
class CrtBackground extends StatefulWidget {
  const CrtBackground({
    super.key,
    this.animate = false,
    this.pattern,
    required this.child,
  });

  final bool animate;
  final Widget? pattern;
  final Widget child;

  @override
  State<CrtBackground> createState() => _CrtBackgroundState();
}

class _CrtBackgroundState extends State<CrtBackground>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _startController();
    }
  }

  @override
  void didUpdateWidget(CrtBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      if (widget.animate) {
        _startController();
      } else {
        _controller?.dispose();
        _controller = null;
      }
    }
  }

  void _startController() {
    _controller ??= AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final showAnimation =
        widget.animate && !MediaQuery.disableAnimationsOf(context);
    final controller = _controller;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _CrtBasePainter(
                  surfaceColor: colorScheme.surface,
                  glowColor: colorScheme.primary,
                ),
              ),
            ),
          ),
        ),
        if (widget.pattern case final pattern?) Positioned.fill(child: pattern),
        const Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _CrtScanlinePainter()),
            ),
          ),
        ),
        if (showAnimation && controller != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: controller,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _AnimatedCrtOverlayPainter(
                      progress: controller.value,
                      glowColor: colorScheme.primary,
                    ),
                  );
                },
              ),
            ),
          ),
        widget.child,
      ],
    );
  }
}

class _CrtBasePainter extends CustomPainter {
  const _CrtBasePainter({required this.surfaceColor, required this.glowColor});

  final Color surfaceColor;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Base dark surface + faint centered phosphor glow.
    final basePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.15),
        radius: 0.95,
        colors: [
          Color.lerp(surfaceColor, glowColor, 0.07) ?? surfaceColor,
          surfaceColor,
          Color.lerp(surfaceColor, Colors.black, 0.45) ?? Colors.black,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);
  }

  @override
  bool shouldRepaint(_CrtBasePainter oldDelegate) {
    return oldDelegate.surfaceColor != surfaceColor ||
        oldDelegate.glowColor != glowColor;
  }
}

class _CrtScanlinePainter extends CustomPainter {
  const _CrtScanlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Subtle horizontal scanlines (1px dark groove every 3px).
    final scanlinePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    const pitch = 3.0;
    for (double y = 0; y < size.height; y += pitch) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), scanlinePaint);
    }

    // Soft CRT corner vignette.
    final vignettePaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 1.05,
        colors: [Colors.transparent, Colors.black.withValues(alpha: 0.35)],
        stops: const [0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, vignettePaint);
  }

  @override
  bool shouldRepaint(_CrtScanlinePainter oldDelegate) => false;
}

class _AnimatedCrtOverlayPainter extends CustomPainter {
  const _AnimatedCrtOverlayPainter({
    required this.progress,
    required this.glowColor,
  });

  final double progress;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Gentle phosphor breathing on the center glow.
    final pulse = 0.5 + 0.5 * math.sin(progress * 2 * math.pi);
    final breathePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.15),
        radius: 0.85,
        colors: [
          glowColor.withValues(alpha: 0.015 + 0.02 * pulse),
          Colors.transparent,
        ],
        stops: const [0.0, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, breathePaint);

    // Slow vertical CRT refresh sweep band.
    final bandHeight = size.height * 0.22;
    final bandTop = -bandHeight + (size.height + bandHeight) * progress;
    final bandRect = Rect.fromLTWH(0, bandTop, size.width, bandHeight);
    final sweepPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          glowColor.withValues(alpha: 0.035),
          Colors.white.withValues(alpha: 0.015),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 0.7, 1.0],
      ).createShader(bandRect);
    canvas.drawRect(bandRect, sweepPaint);
  }

  @override
  bool shouldRepaint(_AnimatedCrtOverlayPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.glowColor != glowColor;
  }
}
