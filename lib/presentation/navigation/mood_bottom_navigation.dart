import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

@visibleForTesting
double resistedNavigationPosition({
  required double startPosition,
  required double dragDelta,
  required double tabWidth,
  required int maxIndex,
}) {
  if (tabWidth <= 0 || maxIndex < 0) {
    return startPosition;
  }
  const followThrough = 0.92;
  const edgeResistance = 0.34;
  const maxOverscroll = 0.22;
  final raw = startPosition + (dragDelta / tabWidth) * followThrough;
  if (raw < 0) {
    return math.max(raw * edgeResistance, -maxOverscroll);
  }
  if (raw > maxIndex) {
    final overscroll = (raw - maxIndex) * edgeResistance;
    return math.min(maxIndex + overscroll, maxIndex + maxOverscroll);
  }
  return raw;
}

@visibleForTesting
int nearestNavigationIndex(double position, int maxIndex) {
  if (maxIndex < 0) {
    return 0;
  }
  return (position + 0.5).floor().clamp(0, maxIndex).toInt();
}

@visibleForTesting
double clampedNavigationPillCenter({
  required double position,
  required double tabWidth,
  required double width,
  required double pillWidth,
  required double scale,
  double edgeInset = 2,
}) {
  if (tabWidth <= 0 || width <= 0 || pillWidth <= 0 || scale <= 0) {
    return 0;
  }
  final rawCenter = (position + 0.5) * tabWidth;
  final halfWidth = pillWidth * scale / 2;
  final minCenter = halfWidth + edgeInset;
  final maxCenter = width - halfWidth - edgeInset;
  if (maxCenter < minCenter) {
    return width / 2;
  }
  return rawCenter.clamp(minCenter, maxCenter).toDouble();
}

@visibleForTesting
bool navigationPillHitTest({
  required Offset localPosition,
  required double pillPosition,
  required double tabWidth,
  required double pillWidth,
  required double height,
  required int maxIndex,
}) {
  if (tabWidth <= 0 || pillWidth <= 0 || height <= 0) {
    return false;
  }
  final clampedPosition = pillPosition.clamp(-0.22, maxIndex + 0.22).toDouble();
  final centerX = (clampedPosition + 0.5) * tabWidth;
  final insideX =
      localPosition.dx >= centerX - pillWidth / 2 &&
      localPosition.dx <= centerX + pillWidth / 2;
  final insideY = localPosition.dy >= 0 && localPosition.dy <= height;
  return insideX && insideY;
}

class MoodBottomNavigation extends StatefulWidget {
  const MoodBottomNavigation({
    required this.currentIndex,
    required this.labels,
    required this.semanticLabel,
    required this.onSelect,
    super.key,
  });

  final int currentIndex;
  final List<String> labels;
  final String semanticLabel;
  final ValueChanged<int> onSelect;

  static const _icons = [
    LucideIcons.home,
    LucideIcons.heart,
    LucideIcons.bookmark,
    LucideIcons.slidersHorizontal,
  ];

  @override
  State<MoodBottomNavigation> createState() => _MoodBottomNavigationState();
}

class _MoodBottomNavigationState extends State<MoodBottomNavigation>
    with TickerProviderStateMixin {
  late final AnimationController _pillPosition;
  late final AnimationController _pillScale;
  var _dragging = false;
  var _dragStartPosition = 0.0;
  var _lastDragTarget = 0;

  int get _maxIndex => math.max(0, widget.labels.length - 1);

  @override
  void initState() {
    super.initState();
    _pillPosition = AnimationController.unbounded(
      vsync: this,
      value: widget.currentIndex.toDouble(),
    );
    _pillScale = AnimationController.unbounded(vsync: this, value: 1);
  }

  @override
  void didUpdateWidget(MoodBottomNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex && !_dragging) {
      _settlePill(widget.currentIndex);
    }
  }

  @override
  void dispose() {
    _pillScale.dispose();
    _pillPosition.dispose();
    super.dispose();
  }

  void _settlePill(int target, {double velocity = 0}) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _pillPosition.value = target.toDouble();
      return;
    }
    // A lightly damped spring makes the indicator settle like a physical pill
    // without feeling loose or laggy.
    _pillPosition.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 0.9, stiffness: 290, damping: 27),
        _pillPosition.value,
        target.toDouble(),
        velocity,
      ),
    );
  }

  void _animatePillScale(double target) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _pillScale.value = target;
      return;
    }
    // Slightly underdamped, but not loose: the pill feels physically picked
    // up while the overshoot remains small enough for a navigation control.
    _pillScale.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 0.75, stiffness: 320, damping: 21),
        _pillScale.value,
        target,
        0,
      ),
    );
  }

  void _startDrag(
    DragStartDetails details, {
    required double tabWidth,
    required double pillWidth,
    required double height,
  }) {
    _dragDeltaX = 0;
    if (!navigationPillHitTest(
      localPosition: details.localPosition,
      pillPosition: _pillPosition.value,
      tabWidth: tabWidth,
      pillWidth: pillWidth,
      height: height,
      maxIndex: _maxIndex,
    )) {
      // The recognizer may win the arena after a horizontal move anywhere on
      // the island, but only a press that began on the active pill is allowed
      // to move it. All other gestures are deliberately inert here so item
      // taps keep their normal behaviour.
      _dragging = false;
      return;
    }
    _dragging = true;
    _lastDragTarget = widget.currentIndex;
    _pillPosition.stop();
    _animatePillScale(1.15);
    _dragStartPosition = _pillPosition.value
        .clamp(0.0, _maxIndex.toDouble())
        .toDouble();
  }

  void _updateDrag(DragUpdateDetails details, double tabWidth) {
    if (!_dragging) {
      return;
    }
    _dragDeltaX += details.delta.dx;
    final next = resistedNavigationPosition(
      startPosition: _dragStartPosition,
      dragDelta: _dragDeltaX,
      tabWidth: tabWidth,
      maxIndex: _maxIndex,
    );
    _pillPosition.value = next;
    final nearest = nearestNavigationIndex(next, _maxIndex);
    if (nearest != _lastDragTarget) {
      _lastDragTarget = nearest;
      widget.onSelect(nearest);
    }
  }

  // Accumulated because drag update details expose only per-event deltas.
  var _dragDeltaX = 0.0;

  void _endDrag(DragEndDetails details, double tabWidth) {
    if (!_dragging) {
      return;
    }
    final target = nearestNavigationIndex(_pillPosition.value, _maxIndex);
    if (target != _lastDragTarget) {
      _lastDragTarget = target;
      widget.onSelect(target);
    }
    _dragging = false;
    _animatePillScale(1);
    final velocity = tabWidth == 0
        ? 0.0
        : details.velocity.pixelsPerSecond.dx / tabWidth;
    _settlePill(target, velocity: velocity);
  }

  void _cancelDrag() {
    if (!_dragging) {
      return;
    }
    _dragging = false;
    _animatePillScale(1);
    _settlePill(widget.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    final itemCount = math.min(
      widget.labels.length,
      MoodBottomNavigation._icons.length,
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
        child: Semantics(
          container: true,
          label: widget.semanticLabel,
          child: Container(
            height: MoodLayoutTokens.bottomNavigationHeight,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: tokens.accent,
              borderRadius: BorderRadius.circular(
                MoodLayoutTokens.navigationRadius,
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.textPrimary.withValues(alpha: 0.07),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
                BoxShadow(
                  color: tokens.textPrimary.withValues(alpha: 0.04),
                  blurRadius: 5,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: itemCount == 0
                ? const SizedBox.shrink()
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final tabWidth = constraints.maxWidth / itemCount;
                      final pillWidth = math.min(88.0, tabWidth - 4);
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragStart: (details) => _startDrag(
                          details,
                          tabWidth: tabWidth,
                          pillWidth: pillWidth,
                          height: constraints.maxHeight,
                        ),
                        onHorizontalDragUpdate: (details) =>
                            _updateDrag(details, tabWidth),
                        onHorizontalDragEnd: (details) =>
                            _endDrag(details, tabWidth),
                        onHorizontalDragCancel: _cancelDrag,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            AnimatedBuilder(
                              animation: Listenable.merge([
                                _pillPosition,
                                _pillScale,
                              ]),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: tokens.surface.withValues(alpha: 0.60),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: tokens.textPrimary.withValues(
                                      alpha: 0.38,
                                    ),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: tokens.textPrimary.withValues(
                                        alpha: 0.09,
                                      ),
                                      blurRadius: 7,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                              builder: (context, pill) {
                                final position = _pillPosition.value
                                    .clamp(-0.22, _maxIndex + 0.22)
                                    .toDouble();
                                final scale = _pillScale.value;
                                final centerX = clampedNavigationPillCenter(
                                  position: position,
                                  tabWidth: tabWidth,
                                  width: constraints.maxWidth,
                                  pillWidth: pillWidth,
                                  scale: scale,
                                );
                                return Positioned(
                                  left: centerX - pillWidth / 2,
                                  top: 0,
                                  bottom: 0,
                                  width: pillWidth,
                                  child: IgnorePointer(
                                    child: Transform.scale(
                                      key: const Key('navigation-pill-scale'),
                                      scale: scale,
                                      child: pill,
                                    ),
                                  ),
                                );
                              },
                            ),
                            Row(
                              children: [
                                for (var index = 0; index < itemCount; index++)
                                  Expanded(
                                    child: _NavigationItem(
                                      icon: MoodBottomNavigation._icons[index],
                                      label: widget.labels[index],
                                      selected: index == widget.currentIndex,
                                      onTap: () => widget.onSelect(index),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        // Tapping an InkWell moves focus to it by default. In the bottom
        // island that focus survives the tab switch and paints a stale ring
        // over the previously selected item. The item remains actionable via
        // Semantics, but does not participate in persistent keyboard focus.
        canRequestFocus: false,
        focusColor: Colors.transparent,
        overlayColor: WidgetStatePropertyAll(
          tokens.surface.withValues(alpha: 0.22),
        ),
        child: SizedBox(
          height: 48,
          child: Center(
            child: AnimatedScale(
              scale: selected ? 1 : 0.94,
              duration: MediaQuery.maybeOf(context)?.disableAnimations ?? false
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              child: Icon(
                icon,
                size: 24,
                color: tokens.textPrimary.withValues(
                  alpha: selected ? 1 : 0.82,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
