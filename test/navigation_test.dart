import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/navigation/mood_bottom_navigation.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';

void main() {
  test('pushed pages use minimal fade transitions instead of heavy slides', () {
    final router = File('lib/app/router.dart').readAsStringSync();
    final cropper = File(
      'lib/presentation/components/cover_cropper_page.dart',
    ).readAsStringSync();

    expect(router, contains('CustomTransitionPage<void>'));
    expect(
      router,
      contains('transitionDuration: const Duration(milliseconds: 120)'),
    );
    expect(
      router,
      contains('reverseTransitionDuration: const Duration(milliseconds: 100)'),
    );
    expect(router, contains('FadeTransition'));
    expect(router, isNot(contains('SlideTransition')));

    expect(cropper, contains('PageRouteBuilder<String>'));
    expect(cropper, contains('FadeTransition'));
    expect(cropper, isNot(contains('MaterialPageRoute')));
  });

  test('nearestNavigationIndex switches only after the midpoint', () {
    expect(nearestNavigationIndex(0, 3), 0);
    expect(nearestNavigationIndex(0.49, 3), 0);
    expect(nearestNavigationIndex(0.5, 3), 1);
    expect(nearestNavigationIndex(1.49, 3), 1);
    expect(nearestNavigationIndex(1.5, 3), 2);
    expect(nearestNavigationIndex(9, 3), 3);
  });

  test(
    'resistedNavigationPosition follows with resistance and clamps edges',
    () {
      final followed = resistedNavigationPosition(
        startPosition: 0,
        dragDelta: 100,
        tabWidth: 100,
        maxIndex: 3,
      );
      expect(followed, closeTo(0.92, 0.001));

      final resistedAtEnd = resistedNavigationPosition(
        startPosition: 3,
        dragDelta: 100,
        tabWidth: 100,
        maxIndex: 3,
      );
      expect(resistedAtEnd, greaterThan(3));
      expect(resistedAtEnd, lessThanOrEqualTo(3.22));

      final resistedAtStart = resistedNavigationPosition(
        startPosition: 0,
        dragDelta: -100,
        tabWidth: 100,
        maxIndex: 3,
      );
      expect(resistedAtStart, lessThan(0));
      expect(resistedAtStart, greaterThanOrEqualTo(-0.22));
    },
  );

  testWidgets('bottom navigation keeps tap selection working', (tester) async {
    var selected = 0;
    await tester.pumpWidget(
      _NavigationHarness(onSelect: (index) => selected = index),
    );
    await tester.pump();

    // Labels are semantic-only, so hit the third icon through its semantics.
    await tester.tap(find.bySemanticsLabel('Bookmarks'));
    await tester.pump();

    expect(selected, 2);
  });

  test('clampedNavigationPillCenter keeps scaled pill inside both ends', () {
    const width = 371.0;
    const tabWidth = width / 4;
    const pillWidth = 88.0;

    for (final scale in [1.0, 1.15]) {
      for (final position in [-0.22, 0.0, 3.0, 3.22]) {
        final center = clampedNavigationPillCenter(
          position: position,
          tabWidth: tabWidth,
          width: width,
          pillWidth: pillWidth,
          scale: scale,
        );
        final halfWidth = pillWidth * scale / 2;
        expect(center - halfWidth, greaterThanOrEqualTo(2));
        expect(center + halfWidth, lessThanOrEqualTo(width - 2));
      }
    }
  });

  test('navigationPillHitTest accepts only the active pill bounds', () {
    const height = 48.0;
    bool hit(double x, [double y = 24]) => navigationPillHitTest(
      localPosition: Offset(x, y),
      pillPosition: 0,
      tabWidth: 100,
      pillWidth: 88,
      height: height,
      maxIndex: 3,
    );

    expect(hit(6), isTrue);
    expect(hit(50), isTrue);
    expect(hit(94), isTrue);
    expect(hit(95), isFalse);
    expect(hit(5), isFalse);
    expect(hit(50, -1), isFalse);
    expect(hit(50, height + 1), isFalse);
  });

  testWidgets('horizontal drag on the active pill switches tabs', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      _NavigationHarness(onSelect: (index) => selected = index),
    );
    await tester.pump();

    final rect = tester.getRect(find.byType(MoodBottomNavigation));
    final activePillCenter = Offset(rect.left + rect.width / 8, rect.center.dy);
    await tester.dragFrom(activePillCenter, const Offset(180, 0));
    await tester.pump();

    expect(selected, greaterThanOrEqualTo(1));
  });

  testWidgets('active pill scales up during drag and returns on release', (
    tester,
  ) async {
    await tester.pumpWidget(_NavigationHarness(onSelect: (_) {}));
    await tester.pump();

    double pillScale() {
      final transform = tester.widget<Transform>(
        find.byKey(const Key('navigation-pill-scale')),
      );
      return transform.transform.getMaxScaleOnAxis();
    }

    final rect = tester.getRect(find.byType(MoodBottomNavigation));
    final activePillCenter = Offset(rect.left + rect.width / 8, rect.center.dy);
    final gesture = await tester.startGesture(activePillCenter);
    await gesture.moveBy(const Offset(28, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(pillScale(), greaterThan(1.05));

    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(pillScale(), closeTo(1, 0.02));
  });

  testWidgets('horizontal drag outside the active pill does not move it', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      _NavigationHarness(onSelect: (index) => selected = index),
    );
    await tester.pump();

    final center = tester.getCenter(find.byType(MoodBottomNavigation));
    await tester.dragFrom(center, const Offset(180, 0));
    await tester.pump();

    expect(selected, 0);
  });
}

class _NavigationHarness extends StatefulWidget {
  const _NavigationHarness({required this.onSelect});

  final ValueChanged<int> onSelect;

  @override
  State<_NavigationHarness> createState() => _NavigationHarnessState();
}

class _NavigationHarnessState extends State<_NavigationHarness> {
  var _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: MoodThemeFactory.resolve(
        themeId: 'powder-rose',
        brightness: Brightness.light,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: MoodBottomNavigation(
            currentIndex: _currentIndex,
            labels: const ['Home', 'Favorites', 'Bookmarks', 'Settings'],
            semanticLabel: 'Main navigation',
            onSelect: (index) {
              setState(() => _currentIndex = index);
              widget.onSelect(index);
            },
          ),
        ),
      ),
    );
  }
}
