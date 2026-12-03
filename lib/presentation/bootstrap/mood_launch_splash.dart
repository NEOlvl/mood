import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// First-frame continuation of the native launch screen.
///
/// Android 12+ can only show static centred artwork in its system splash. This
/// overlay recreates the animated vector scene from
/// `docs/design/mood-splash.html`: the moon rises for 2.2 s with
/// `cubic-bezier(.2,.7,.2,1)`, the word fades in after 0.3 s over 1.4 s, the
/// orbit is drawn after 0.5 s over 2.2 s, and the stars/glow/background keep
/// their gentle periodic motion. The HTML loading bar itself runs for 4.4 s;
/// because the overlay is deliberately capped at roughly 2.5 s, its easing is
/// preserved but its fill is mapped onto the 2.2 s entrance window so the
/// visible sequence can complete instead of stopping half-way.
class MoodLaunchSplashOverlay extends StatefulWidget {
  const MoodLaunchSplashOverlay({required this.child, super.key});

  final Widget child;

  @override
  State<MoodLaunchSplashOverlay> createState() =>
      _MoodLaunchSplashOverlayState();
}

class _MoodLaunchSplashOverlayState extends State<MoodLaunchSplashOverlay>
    with SingleTickerProviderStateMixin {
  static const _holdDuration = Duration(milliseconds: 2200);
  static const _fadeDuration = Duration(milliseconds: 300);
  static const _animationClockDuration = Duration(milliseconds: 2500);

  late final AnimationController _clock;
  Timer? _fadeTimer;
  Timer? _removeTimer;
  var _fading = false;
  var _visible = true;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      duration: _animationClockDuration,
    );
    // The native Android splash is removed when the first Flutter frame is
    // presented. Start the clock only after that frame; otherwise fast engine
    // initialization can consume visible animation time while the native
    // splash is still covering this overlay.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _fadeTimer != null) {
        return;
      }
      final reduceMotion =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (reduceMotion) {
        // This mirrors the mockup's prefers-reduced-motion rule, which reduces
        // CSS animation durations to nearly zero.
        _clock.duration = const Duration(milliseconds: 420);
      }
      _clock.forward();
      final hold = reduceMotion
          ? const Duration(milliseconds: 120)
          : _holdDuration;
      final fade = reduceMotion
          ? const Duration(milliseconds: 20)
          : _fadeDuration;
      _fadeTimer = Timer(hold, () {
        if (mounted) {
          setState(() => _fading = true);
        }
      });
      // Implicit animations are frame-quantized and their end callback can be
      // delayed by a frame. A separate hard removal timer guarantees the
      // promised startup ceiling even on a busy first frame.
      _removeTimer = Timer(hold + fade, () {
        if (mounted) {
          setState(() => _visible = false);
        }
      });
    });
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    _removeTimer?.cancel();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_visible)
          ExcludeSemantics(
            key: const Key('mood-launch-splash-overlay'),
            child: IgnorePointer(
              ignoring: _fading,
              child: AnimatedOpacity(
                opacity: _fading ? 0 : 1,
                duration: reduceMotion
                    ? const Duration(milliseconds: 20)
                    : _fadeDuration,
                curve: Curves.ease,
                onEnd: () {
                  if (mounted && _fading) {
                    setState(() => _visible = false);
                  }
                },
                child: _MoodSplashScene(animation: _clock),
              ),
            ),
          ),
      ],
    );
  }
}

class _MoodSplashScene extends StatelessWidget {
  const _MoodSplashScene({required this.animation});

  final Animation<double> animation;

  static const _clockSeconds = 2.5;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final logoWidth = math.min(constraints.maxWidth * 0.92, 360.0);
        final logoHeight = logoWidth * 170 / 520;
        final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
        return AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final seconds = animation.value * _clockSeconds;
            return Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _SplashBackgroundPainter(seconds: seconds),
                ),
                Positioned(
                  left: (constraints.maxWidth - logoWidth) / 2,
                  top: constraints.maxHeight * 0.41 - logoHeight / 2,
                  width: logoWidth,
                  height: logoHeight,
                  child: CustomPaint(
                    painter: _SplashLogoPainter(seconds: seconds),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 64 + bottomInset,
                  child: Center(
                    child: SizedBox(
                      width: 120,
                      height: 3,
                      child: CustomPaint(
                        painter: _SplashProgressPainter(seconds: seconds),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SplashPalette {
  const _SplashPalette._();

  static const canvasTop = Color(0xFFF0E4E1);
  static const canvasMiddle = Color(0xFFF4E8E6);
  static const canvasBottom = Color(0xFFF9F1EF);
  static const primary = Color(0xFF8F4E55);
  static const line = Color(0xFFB98089);
  static const deepBlob = Color(0xFFD9A9A6);
  static const paleBlob = Color(0xFFE4C3C0);
  static const starLight = Color(0xFFFFF8F2);
  static const orbit = Color(0xFFA56B73);
  static const moonA = Color(0xFFFFFAF6);
  static const moonB = Color(0xFFFFF4EC);
  static const glow = Color(0xFFFFF1E2);
}

class _SplashBackgroundPainter extends CustomPainter {
  const _SplashBackgroundPainter({required this.seconds});

  final double seconds;

  static const _designWidth = 852.0;
  static const _designHeight = 1846.0;

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _SplashPalette.canvasTop,
          _SplashPalette.canvasMiddle,
          _SplashPalette.canvasBottom,
        ],
        stops: [0, 0.55, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, backgroundPaint);

    canvas.save();
    final scale = math.max(
      size.width / _designWidth,
      size.height / _designHeight,
    );
    canvas.translate(
      (size.width - _designWidth * scale) / 2,
      (size.height - _designHeight * scale) / 2,
    );
    canvas.scale(scale);

    _drawTopShapes(canvas);
    _drawDriftingBlobGroup(
      canvas,
      duration: 9,
      reverse: false,
      paintShapes: (c) {
        c.drawCircle(
          const Offset(800, 1265),
          170,
          Paint()..color = _SplashPalette.paleBlob.withValues(alpha: 0.4),
        );
        c.drawOval(
          Rect.fromCenter(
            center: const Offset(700, 1530),
            width: 660,
            height: 540,
          ),
          Paint()..color = _SplashPalette.deepBlob.withValues(alpha: 0.34),
        );
      },
    );
    _drawDriftingBlobGroup(
      canvas,
      duration: 11,
      reverse: true,
      paintShapes: (c) {
        c.drawOval(
          Rect.fromCenter(
            center: const Offset(400, 1680),
            width: 460,
            height: 580,
          ),
          Paint()..color = _SplashPalette.paleBlob.withValues(alpha: 0.45),
        );
        c.drawOval(
          Rect.fromCenter(
            center: const Offset(800, 1760),
            width: 500,
            height: 400,
          ),
          Paint()..color = _SplashPalette.deepBlob.withValues(alpha: 0.45),
        );
      },
    );

    final bottomLine = Path()
      ..moveTo(498, 1846)
      ..cubicTo(520, 1700, 650, 1580, 852, 1525);
    canvas.drawPath(
      bottomLine,
      Paint()
        ..color = _SplashPalette.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    _drawMoon(canvas);
    _drawSparkles(canvas);
    canvas.restore();
  }

  void _drawTopShapes(Canvas canvas) {
    final backBlob = Path()
      ..moveTo(0, 0)
      ..lineTo(345, 0)
      ..cubicTo(382, 110, 330, 192, 220, 236)
      ..cubicTo(130, 272, 50, 340, 0, 412)
      ..close();
    canvas.drawPath(
      backBlob,
      Paint()..color = _SplashPalette.deepBlob.withValues(alpha: 0.55),
    );

    final frontBlob = Path()
      ..moveTo(0, 0)
      ..lineTo(442, 0)
      ..cubicTo(442, 142, 382, 242, 250, 302)
      ..cubicTo(140, 352, 50, 412, 0, 482)
      ..close();
    canvas.drawPath(
      frontBlob,
      Paint()..color = _SplashPalette.paleBlob.withValues(alpha: 0.45),
    );

    final contour = Path()
      ..moveTo(558, 0)
      ..cubicTo(553, 122, 470, 232, 300, 302)
      ..cubicTo(150, 362, 40, 422, 0, 482);
    canvas.drawPath(
      contour,
      Paint()
        ..color = _SplashPalette.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _drawDriftingBlobGroup(
    Canvas canvas, {
    required double duration,
    required bool reverse,
    required void Function(Canvas canvas) paintShapes,
  }) {
    final phase = (seconds / duration) % 2;
    final alternating = phase <= 1 ? phase : 2 - phase;
    final eased = Curves.easeInOut.transform(alternating);
    final direction = reverse ? 1 - eased : eased;
    canvas.save();
    canvas.translate(-16 * direction, 0);
    paintShapes(canvas);
    canvas.restore();
  }

  void _drawMoon(Canvas canvas) {
    // .sp-moon: opacity 0 -> 1 and translateY(30px) -> 0 over 2.2 s with
    // cubic-bezier(.2,.7,.2,1).
    final entrance = const Cubic(
      0.2,
      0.7,
      0.2,
      1,
    ).transform((seconds / 2.2).clamp(0.0, 1.0).toDouble());
    if (entrance <= 0) {
      return;
    }

    final glowWave = 0.5 - 0.5 * math.cos(2 * math.pi * (seconds / 4.5 % 1));
    final glowScale = 0.96 + 0.09 * glowWave;
    final glowOpacity = (0.55 + 0.45 * glowWave) * entrance;

    canvas.save();
    canvas.translate(0, 30 * (1 - entrance));

    canvas.save();
    canvas.translate(486, 1418);
    canvas.scale(glowScale);
    canvas.translate(-486, -1418);
    canvas.drawCircle(
      const Offset(486, 1418),
      220,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                _SplashPalette.glow.withValues(alpha: 0.6 * glowOpacity),
                _SplashPalette.glow.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(center: const Offset(486, 1418), radius: 220),
            ),
    );
    canvas.restore();

    final moonRect = Rect.fromCircle(
      center: const Offset(486, 1416),
      radius: 140,
    );
    final outer = Path()..addOval(moonRect);
    final cutout = Path()
      ..addOval(Rect.fromCircle(center: const Offset(534, 1386), radius: 128));
    final crescent = Path.combine(PathOperation.difference, outer, cutout);
    canvas.drawPath(
      crescent,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, 0.1),
          radius: 0.75,
          colors: [
            _SplashPalette.moonA.withValues(alpha: entrance),
            _SplashPalette.moonB.withValues(alpha: 0.78 * entrance),
          ],
        ).createShader(moonRect),
    );
    canvas.restore();
  }

  void _drawSparkles(Canvas canvas) {
    const sparkles = [
      _Sparkle(732, 510, 26, _SplashPalette.primary, 0),
      _Sparkle(700, 1105, 18, _SplashPalette.primary, 1.6),
      _Sparkle(127, 1495, 26, _SplashPalette.primary, 0.4),
      _Sparkle(103, 665, 18, _SplashPalette.primary, 1.2),
      _Sparkle(227, 157, 15, _SplashPalette.starLight, 0.6),
      _Sparkle(628, 330, 10, _SplashPalette.starLight, 1.9),
      _Sparkle(133, 797, 10, _SplashPalette.starLight, 0.2),
      _Sparkle(178, 1226, 10, _SplashPalette.starLight, 1.4),
      _Sparkle(672, 1371, 10, _SplashPalette.starLight, 2.3),
      _Sparkle(755, 1189, 9, _SplashPalette.starLight, 0.9),
      _Sparkle(310, 1672, 9, _SplashPalette.starLight, 2),
      _Sparkle(512, 404, 7, _SplashPalette.starLight, 1.1),
    ];
    for (final sparkle in sparkles) {
      final twinkle = _twinkle(seconds, sparkle.delay);
      _drawSparkle(
        canvas,
        center: Offset(sparkle.x, sparkle.y),
        radius: sparkle.radius * twinkle.scale,
        color: sparkle.color.withValues(alpha: twinkle.opacity),
      );
    }

    const dots = [
      _Sparkle(688, 208, 5, _SplashPalette.primary, 0.3),
      _Sparkle(158, 496, 4, _SplashPalette.primary, 1.5),
      _Sparkle(143, 1116, 4, _SplashPalette.primary, 0.9),
      _Sparkle(253, 1297, 4, _SplashPalette.primary, 2.1),
      _Sparkle(805, 648, 3, _SplashPalette.primary, 1.7),
    ];
    for (final dot in dots) {
      final twinkle = _twinkle(seconds, dot.delay);
      canvas.drawCircle(
        Offset(dot.x, dot.y),
        dot.radius * twinkle.scale,
        Paint()..color = dot.color.withValues(alpha: 0.7 * twinkle.opacity),
      );
    }
  }

  static _Twinkle _twinkle(double seconds, double delay) {
    final phase = ((seconds + delay) / 3.4) % 1;
    final wave = 0.5 - 0.5 * math.cos(2 * math.pi * phase);
    return _Twinkle(opacity: 0.3 + 0.7 * wave, scale: 0.75 + 0.37 * wave);
  }

  static void _drawSparkle(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    final sparkle = Path()
      ..moveTo(0, -1)
      ..quadraticBezierTo(0.1, -0.1, 1, 0)
      ..quadraticBezierTo(0.1, 0.1, 0, 1)
      ..quadraticBezierTo(-0.1, 0.1, -1, 0)
      ..quadraticBezierTo(-0.1, -0.1, 0, -1)
      ..close();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(radius);
    canvas.drawPath(sparkle, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SplashBackgroundPainter oldDelegate) =>
      oldDelegate.seconds != seconds;
}

class _SplashLogoPainter extends CustomPainter {
  const _SplashLogoPainter({required this.seconds});

  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 520;
    canvas.save();
    canvas.scale(scale);

    _drawOrbit(canvas);
    _drawWord(canvas);

    final twinkle = _SplashBackgroundPainter._twinkle(seconds, 0);
    _SplashBackgroundPainter._drawSparkle(
      canvas,
      center: const Offset(462, 40),
      radius: 15 * twinkle.scale,
      color: _SplashPalette.primary.withValues(alpha: twinkle.opacity),
    );
    canvas.restore();
  }

  void _drawOrbit(Canvas canvas) {
    // .sp-orbit: stroke-dashoffset 1 -> 0 over 2.2 s after a 0.5 s delay.
    final progress = Curves.ease.transform(
      ((seconds - 0.5) / 2.2).clamp(0.0, 1.0).toDouble(),
    );
    if (progress <= 0) {
      return;
    }
    final orbit = Path()
      ..addOval(
        Rect.fromCenter(center: const Offset(260, 92), width: 430, height: 68),
      );
    final rotation = Matrix4.identity()
      ..translateByDouble(260.0, 92.0, 0, 1)
      ..rotateZ(-8 * math.pi / 180)
      ..translateByDouble(-260.0, -92.0, 0, 1);
    final rotated = orbit.transform(rotation.storage);
    final paint = Paint()
      ..color = _SplashPalette.orbit
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (final metric in rotated.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  void _drawWord(Canvas canvas) {
    // .sp-word: opacity 0 -> 1 over 1.4 s after a 0.3 s delay.
    final opacity = Curves.ease.transform(
      ((seconds - 0.3) / 1.4).clamp(0.0, 1.0).toDouble(),
    );
    if (opacity <= 0) {
      return;
    }

    TextPainter layout(TextStyle style) => TextPainter(
      text: TextSpan(text: 'Mood', style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    const fontSize = 124.0;
    final stroke = layout(
      TextStyle(
        fontFamily: 'Cormorant Garamond',
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        height: 1,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 9
          ..color = _SplashPalette.canvasMiddle.withValues(alpha: opacity),
      ),
    );
    final fill = layout(
      TextStyle(
        fontFamily: 'Cormorant Garamond',
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        height: 1,
        color: _SplashPalette.primary.withValues(alpha: opacity),
      ),
    );
    final metrics = fill.computeLineMetrics().first;
    final top = 124 - metrics.baseline;
    final left = 260 - fill.width / 2;
    final offset = Offset(left, top);
    stroke.paint(canvas, offset);
    fill.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_SplashLogoPainter oldDelegate) =>
      oldDelegate.seconds != seconds;
}

class _SplashProgressPainter extends CustomPainter {
  const _SplashProgressPainter({required this.seconds});

  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(2),
    );
    canvas.drawRRect(
      track,
      Paint()..color = _SplashPalette.primary.withValues(alpha: 0.18),
    );

    // The HTML bar runs for 4.4 s, longer than the allowed startup ceiling.
    // Keep its ease-in-out motion but map the fill onto the 2.2 s entrance
    // window; otherwise the decorative indicator visibly abandons the launch
    // at roughly half progress on every cold start.
    final progress = Curves.easeInOut.transform(
      (seconds / 2.2).clamp(0.0, 1.0).toDouble(),
    );
    if (progress <= 0) {
      return;
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width * progress, size.height),
        const Radius.circular(2),
      ),
      Paint()..color = _SplashPalette.primary,
    );
  }

  @override
  bool shouldRepaint(_SplashProgressPainter oldDelegate) =>
      oldDelegate.seconds != seconds;
}

class _Sparkle {
  const _Sparkle(this.x, this.y, this.radius, this.color, this.delay);

  final double x;
  final double y;
  final double radius;
  final Color color;
  final double delay;
}

class _Twinkle {
  const _Twinkle({required this.opacity, required this.scale});

  final double opacity;
  final double scale;
}
