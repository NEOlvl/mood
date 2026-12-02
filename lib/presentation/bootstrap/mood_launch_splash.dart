import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

/// Short first-frame continuation of the native launch screen.
///
/// Android 12+ can only show a centred icon in its system splash. This overlay
/// keeps the static artwork from docs/design/mood-splash.html visible briefly
/// while the real application is already building underneath, then fades out.
class MoodLaunchSplashOverlay extends StatefulWidget {
  const MoodLaunchSplashOverlay({required this.child, super.key});

  final Widget child;

  @override
  State<MoodLaunchSplashOverlay> createState() =>
      _MoodLaunchSplashOverlayState();
}

class _MoodLaunchSplashOverlayState extends State<MoodLaunchSplashOverlay> {
  static const _holdDuration = Duration(milliseconds: 420);
  static const _fadeDuration = Duration(milliseconds: 180);

  Timer? _timer;
  var _fading = false;
  var _visible = true;

  @override
  void initState() {
    super.initState();
    // The native Android splash is removed when the first Flutter frame is
    // presented. Start the hold only after that frame; otherwise fast engine
    // initialization can consume most of the visible hold time while the
    // native splash is still covering this overlay.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _timer != null) {
        return;
      }
      _timer = Timer(_holdDuration, () {
        if (mounted) {
          setState(() => _fading = true);
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_visible)
          IgnorePointer(
            ignoring: _fading,
            child: AnimatedOpacity(
              opacity: _fading ? 0 : 1,
              duration: _fadeDuration,
              onEnd: () {
                if (mounted && _fading) {
                  setState(() => _visible = false);
                }
              },
              child: ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.canvas,
                    image: const DecorationImage(
                      image: AssetImage(
                        'assets/brand/splash-screen-portrait.webp',
                      ),
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
