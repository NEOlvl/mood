import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

/// Centered capsule toast: `textPrimary` at 88% background, `canvas` 13px/500
/// text (both from the active theme tokens), pill radius,
/// floating ~100px above the bottom edge (clear of the bottom navigation).
class MoodToast {
  const MoodToast._();

  static OverlayEntry? _current;

  static void show(BuildContext context, String message) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }
    _current?.remove();
    _current = null;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _MoodToastCapsule(
        message: message,
        onFinished: () {
          if (identical(_current, entry)) {
            _current = null;
          }
          entry.remove();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }
}

class _MoodToastCapsule extends StatefulWidget {
  const _MoodToastCapsule({required this.message, required this.onFinished});

  final String message;
  final VoidCallback onFinished;

  @override
  State<_MoodToastCapsule> createState() => _MoodToastCapsuleState();
}

class _MoodToastCapsuleState extends State<_MoodToastCapsule> {
  double _opacity = 0;
  Timer? _timer;
  Timer? _removeTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _opacity = 1);
      }
    });
    _timer = Timer(const Duration(milliseconds: 2200), _dismiss);
  }

  void _dismiss() {
    if (!mounted) {
      return;
    }
    setState(() => _opacity = 0);
    _removeTimer = Timer(const Duration(milliseconds: 260), () {
      if (mounted) {
        widget.onFinished();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _removeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            left: 20,
            right: 20,
            bottom: 100 + bottomInset,
            child: Center(
              child: AnimatedOpacity(
                opacity: _opacity,
                duration: const Duration(milliseconds: 250),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: context.moodTokens.textPrimary.withValues(
                      alpha: 0.88,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    widget.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: context.moodTokens.canvas,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
