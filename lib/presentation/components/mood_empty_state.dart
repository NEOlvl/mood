import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class MoodEmptyState extends StatelessWidget {
  const MoodEmptyState({
    required this.title,
    required this.message,
    super.key,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return MoodDashedBorder(
      color: tokens.border,
      radius: 20,
      width: 1,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
        decoration: BoxDecoration(
          color: tokens.surface.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontFamily: 'Lora', fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tokens.textSecondary, fontSize: 13),
            ),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

/// Reusable dashed-border container (`.qt-empty`, `.panel-empty`,
/// `.bm-empty` in the prototype).
class MoodDashedBorder extends StatelessWidget {
  const MoodDashedBorder({
    required this.color,
    required this.radius,
    required this.child,
    super.key,
    this.width = 1.5,
    this.dashWidth = 7,
    this.dashSpace = 5,
  });

  final Color color;
  final double radius;
  final double width;
  final double dashWidth;
  final double dashSpace;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: color,
        radius: radius,
        width: width,
        dashWidth: dashWidth,
        dashSpace: dashSpace,
      ),
      child: child,
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.width,
    required this.dashWidth,
    required this.dashSpace,
  });

  final Color color;
  final double radius;
  final double width;
  final double dashWidth;
  final double dashSpace;

  @override
  void paint(Canvas canvas, Size size) {
    // This painter is used in several adaptive empty states. Invalid geometry
    // (zero-size layouts, NaN widths or a zero dash gap) must fail closed:
    // otherwise path metrics can loop forever or produce hairline stroke noise
    // that looks like rendering corruption on some devices.
    if (!size.width.isFinite ||
        !size.height.isFinite ||
        size.width <= 1 ||
        size.height <= 1 ||
        !width.isFinite ||
        width <= 0 ||
        !dashWidth.isFinite ||
        dashWidth <= 0 ||
        !dashSpace.isFinite ||
        dashSpace <= 0) {
      return;
    }

    final inset = math.min(width / 2, math.min(size.width, size.height) / 2);
    final rect = (Offset.zero & size).deflate(inset);
    if (rect.width <= 0 || rect.height <= 0) {
      return;
    }
    final safeRadius = radius.isFinite
        ? radius.clamp(0.0, math.min(rect.width, rect.height) / 2).toDouble()
        : 0.0;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(safeRadius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;

    for (final metric in path.computeMetrics()) {
      if (!metric.length.isFinite || metric.length <= 0) {
        continue;
      }
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dashWidth, metric.length);
        if (end <= distance) {
          break;
        }
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.width != width ||
        oldDelegate.dashWidth != dashWidth ||
        oldDelegate.dashSpace != dashSpace;
  }
}
