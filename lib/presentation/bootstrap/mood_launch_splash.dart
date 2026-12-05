import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

/// First-frame continuation of the native launch screen.
///
/// Android 12+ can only show static centred artwork in its system splash. This
/// overlay recreates the animated vector scene from
/// `docs/design/mood-splash.html`: the moon rises for 2.2 s with
/// `cubic-bezier(.2,.7,.2,1)`, the word fades in after 0.3 s over 1.4 s, the
/// orbit is drawn after 0.5 s over 2.2 s, and the stars/glow/background keep
/// their gentle periodic motion. The HTML loading bar itself runs for 4.4 s;
/// because the overlay is deliberately capped at roughly 3.4 s, its easing is
/// preserved but its fill is mapped onto the entrance window so the visible
/// sequence can complete instead of stopping half-way.
class MoodLaunchSplashOverlay extends StatefulWidget {
  const MoodLaunchSplashOverlay({required this.child, super.key});

  final Widget child;

  @override
  State<MoodLaunchSplashOverlay> createState() =>
      _MoodLaunchSplashOverlayState();
}

class _MoodLaunchSplashOverlayState extends State<MoodLaunchSplashOverlay>
    with SingleTickerProviderStateMixin {
  static const _holdDuration = Duration(milliseconds: 3050);
  static const _fadeDuration = Duration(milliseconds: 350);
  static const _animationClockDuration = Duration(milliseconds: 3400);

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

  static const _clockSeconds = 3.4;

  @override
  Widget build(BuildContext context) {
    final palette = _SplashPalette.fromMoodTokens(context.moodTokens);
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
                  painter: _SplashBackgroundPainter(seconds: seconds, palette: palette),
                ),
                Positioned(
                  left: (constraints.maxWidth - logoWidth) / 2,
                  top: constraints.maxHeight * 0.41 - logoHeight / 2,
                  width: logoWidth,
                  height: logoHeight,
                  child: CustomPaint(
                    painter: _SplashLogoPainter(seconds: seconds, palette: palette),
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
                        painter: _SplashProgressPainter(seconds: seconds, palette: palette),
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
  const _SplashPalette({
    required this.canvasTop,
    required this.canvasMiddle,
    required this.canvasBottom,
    required this.primary,
    required this.line,
    required this.deepBlob,
    required this.paleBlob,
    required this.starLight,
    required this.orbit,
    required this.moonA,
    required this.moonB,
    required this.glow,
  });

  factory _SplashPalette.fromMoodTokens(MoodThemeTokens tokens) {
    final dark = tokens.canvas.computeLuminance() < 0.35;
    final moonBase = dark ? tokens.textPrimary : const Color(0xFFFFFAF6);
    return _SplashPalette(
      canvasTop: tokens.canvas,
      canvasMiddle: Color.lerp(tokens.canvas, tokens.surface, 0.62)!,
      canvasBottom: tokens.surface,
      primary: tokens.active,
      line: Color.lerp(tokens.active, tokens.textSecondary, dark ? 0.25 : 0.45)!,
      deepBlob: tokens.accent,
      paleBlob: Color.lerp(tokens.accent, tokens.surface, dark ? 0.28 : 0.48)!,
      starLight: dark ? tokens.textPrimary : const Color(0xFFFFF8F2),
      orbit: tokens.active,
      moonA: moonBase,
      moonB: Color.lerp(moonBase, tokens.highlight, 0.18)!,
      glow: Color.lerp(tokens.highlight, tokens.surface, 0.35)!,
    );
  }

  final Color canvasTop;
  final Color canvasMiddle;
  final Color canvasBottom;
  final Color primary;
  final Color line;
  final Color deepBlob;
  final Color paleBlob;
  final Color starLight;
  final Color orbit;
  final Color moonA;
  final Color moonB;
  final Color glow;
}

class _SplashBackgroundPainter extends CustomPainter {
  const _SplashBackgroundPainter({required this.seconds, required this.palette});

  final double seconds;
  final _SplashPalette palette;

  static const _designWidth = 852.0;
  static const _designHeight = 1846.0;

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          palette.canvasTop,
          palette.canvasMiddle,
          palette.canvasBottom,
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
          Paint()..color = palette.paleBlob.withValues(alpha: 0.4),
        );
        c.drawOval(
          Rect.fromCenter(
            center: const Offset(700, 1530),
            width: 660,
            height: 540,
          ),
          Paint()..color = palette.deepBlob.withValues(alpha: 0.34),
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
          Paint()..color = palette.paleBlob.withValues(alpha: 0.45),
        );
        c.drawOval(
          Rect.fromCenter(
            center: const Offset(800, 1760),
            width: 500,
            height: 400,
          ),
          Paint()..color = palette.deepBlob.withValues(alpha: 0.45),
        );
      },
    );

    final bottomLine = Path()
      ..moveTo(498, 1846)
      ..cubicTo(520, 1700, 650, 1580, 852, 1525);
    canvas.drawPath(
      bottomLine,
      Paint()
        ..color = palette.line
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
      Paint()..color = palette.deepBlob.withValues(alpha: 0.55),
    );

    final frontBlob = Path()
      ..moveTo(0, 0)
      ..lineTo(442, 0)
      ..cubicTo(442, 142, 382, 242, 250, 302)
      ..cubicTo(140, 352, 50, 412, 0, 482)
      ..close();
    canvas.drawPath(
      frontBlob,
      Paint()..color = palette.paleBlob.withValues(alpha: 0.45),
    );

    final contour = Path()
      ..moveTo(558, 0)
      ..cubicTo(553, 122, 470, 232, 300, 302)
      ..cubicTo(150, 362, 40, 422, 0, 482);
    canvas.drawPath(
      contour,
      Paint()
        ..color = palette.line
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
                palette.glow.withValues(alpha: 0.6 * glowOpacity),
                palette.glow.withValues(alpha: 0),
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
            palette.moonA.withValues(alpha: entrance),
            palette.moonB.withValues(alpha: 0.78 * entrance),
          ],
        ).createShader(moonRect),
    );
    canvas.restore();
  }

  void _drawSparkles(Canvas canvas) {
    final sparkles = [
      _Sparkle(732, 510, 26, palette.primary, 0),
      _Sparkle(700, 1105, 18, palette.primary, 1.6),
      _Sparkle(127, 1495, 26, palette.primary, 0.4),
      _Sparkle(103, 665, 18, palette.primary, 1.2),
      _Sparkle(227, 157, 15, palette.starLight, 0.6),
      _Sparkle(628, 330, 10, palette.starLight, 1.9),
      _Sparkle(133, 797, 10, palette.starLight, 0.2),
      _Sparkle(178, 1226, 10, palette.starLight, 1.4),
      _Sparkle(672, 1371, 10, palette.starLight, 2.3),
      _Sparkle(755, 1189, 9, palette.starLight, 0.9),
      _Sparkle(310, 1672, 9, palette.starLight, 2),
      _Sparkle(512, 404, 7, palette.starLight, 1.1),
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

    final dots = [
      _Sparkle(688, 208, 5, palette.primary, 0.3),
      _Sparkle(158, 496, 4, palette.primary, 1.5),
      _Sparkle(143, 1116, 4, palette.primary, 0.9),
      _Sparkle(253, 1297, 4, palette.primary, 2.1),
      _Sparkle(805, 648, 3, palette.primary, 1.7),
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
      oldDelegate.seconds != seconds || oldDelegate.palette != palette;
}

class _SplashLogoPainter extends CustomPainter {
  const _SplashLogoPainter({required this.seconds, required this.palette});

  final double seconds;
  final _SplashPalette palette;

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
      color: palette.primary.withValues(alpha: twinkle.opacity),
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
      ..color = palette.orbit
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
          ..color = palette.canvasMiddle.withValues(alpha: opacity),
      ),
    );
    final fill = layout(
      TextStyle(
        fontFamily: 'Cormorant Garamond',
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        height: 1,
        color: palette.primary.withValues(alpha: opacity),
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
      oldDelegate.seconds != seconds || oldDelegate.palette != palette;
}

class _SplashProgressPainter extends CustomPainter {
  const _SplashProgressPainter({required this.seconds, required this.palette});

  final double seconds;
  final _SplashPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(2),
    );
    canvas.drawRRect(
      track,
      Paint()..color = palette.primary.withValues(alpha: 0.18),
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
      Paint()..color = palette.primary,
    );
  }

  @override
  bool shouldRepaint(_SplashProgressPainter oldDelegate) =>
      oldDelegate.seconds != seconds || oldDelegate.palette != palette;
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
