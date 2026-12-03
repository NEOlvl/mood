import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/bootstrap/mood_launch_splash.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';

void main() {
  testWidgets('launch splash plays the intro before fading out', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MoodThemeFactory.resolve(
          themeId: 'powder-rose',
          brightness: Brightness.light,
        ),
        home: const MoodLaunchSplashOverlay(
          child: Scaffold(body: Text('application content')),
        ),
      ),
    );

    final overlay = find.byKey(const Key('mood-launch-splash-overlay'));
    expect(overlay, findsOneWidget);

    double opacity() => tester
        .widget<AnimatedOpacity>(
          find.descendant(of: overlay, matching: find.byType(AnimatedOpacity)),
        )
        .opacity;

    // The finite moon entrance from the mockup lasts 2.2 seconds. Shortly
    // before its end the overlay must still be fully opaque instead of
    // flashing away after the first frame.
    await tester.pump(const Duration(milliseconds: 2100));
    expect(overlay, findsOneWidget);
    expect(opacity(), 1);

    await tester.pump(const Duration(milliseconds: 100));
    expect(overlay, findsOneWidget);
    expect(opacity(), 0);

    // The fade lasts another 300 ms, putting the total startup ceiling at
    // roughly 2.5 seconds including the intro.
    await tester.pump(const Duration(milliseconds: 299));
    expect(overlay, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(overlay, findsNothing);
    expect(find.text('application content'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
