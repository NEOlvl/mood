import 'package:flutter/services.dart';

/// Switches the Android launcher icon by enabling exactly one of the
/// activity-aliases declared in the manifest. Component enabled states persist
/// across reboots and updates, so this only needs to run when the selection
/// changes; it is re-applied on startup as cheap insurance because the native
/// side skips no-op transitions.
class LauncherIconService {
  static const _channel = MethodChannel('mood/icon');

  Future<void> apply(String iconId) async {
    try {
      await _channel.invokeMethod<void>('setLauncherIcon', <String, String>{
        'slot': iconId,
      });
    } on MissingPluginException {
      // Non-Android platforms and widget tests have no handler.
    } on PlatformException {
      // Icon switching is best-effort: a failure must never break settings.
    }
  }

  /// Currently enabled launcher slot according to PackageManager. Null where
  /// the platform handler is missing (tests, non-Android platforms).
  Future<String?> enabledSlot() async {
    try {
      return await _channel.invokeMethod<String>('getEnabledIconSlot');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
