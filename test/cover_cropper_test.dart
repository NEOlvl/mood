import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/theme/app_theme_settings.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/cover_cropper_page.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cover cropper pans and pinch-zooms a wide image', (tester) async {
    final sourcePath = File('test/fixtures/crop_wide_test.png').absolute.path;
    // Decoding through dart:ui is real asynchronous engine work rather than a
    // fake-async timer, so let the event loop run before pumping the state
    // update and the post-frame transform reset.
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          theme: MoodThemeFactory.resolve(
            themeId: AppThemeSettings.initial.themeId,
            brightness: Brightness.light,
          ),
          home: CoverCropperPage(sourcePath: sourcePath),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    await tester.pump();

    final viewport = find.byKey(const Key('cover-crop-viewport'));
    expect(viewport, findsOneWidget);
    double imageOffsetX() {
      final paint = tester.widget<CustomPaint>(
        find.descendant(of: viewport, matching: find.byType(CustomPaint)),
      );
      final dynamic imagePainter = paint.painter;
      return (imagePainter.offset as Offset).dx;
    }

    final initialOffset = imageOffsetX();
    expect(initialOffset, lessThan(0));

    final gesture = await tester.startGesture(tester.getCenter(viewport));
    await gesture.moveBy(const Offset(-90, 0));
    await tester.pump();

    expect(imageOffsetX(), lessThan(initialOffset));
    await gesture.up();
    await tester.pump();

    double imageScale() {
      final paint = tester.widget<CustomPaint>(
        find.descendant(of: viewport, matching: find.byType(CustomPaint)),
      );
      final dynamic imagePainter = paint.painter;
      return imagePainter.scale as double;
    }

    final initialScale = imageScale();
    final center = tester.getCenter(viewport);
    final leftFinger = await tester.startGesture(
      center + const Offset(-40, 0),
    );
    final rightFinger = await tester.startGesture(
      center + const Offset(40, 0),
    );
    await leftFinger.moveBy(const Offset(-35, 0));
    await rightFinger.moveBy(const Offset(35, 0));
    await tester.pump();

    expect(imageScale(), greaterThan(initialScale));
    await leftFinger.up();
    await rightFinger.up();
    await tester.pump();
  });
}
