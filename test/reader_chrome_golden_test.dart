import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/presentation/screens/reader/reader_chrome.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

// First deterministic golden coverage, starting small per
// .devin/skills/mood-visual-regression: a design-system component in all
// three reader themes on a fixed surface. If this proves brittle across the
// Windows/Linux boundary, the harness — not the components — must be fixed.
Future<void> loadGoldenFonts() async {
  // Only the icon font is loaded. Text deliberately renders with the
  // flutter_test fallback: experiments showed Inter (a variable TTF) does
  // not resolve reliably inside widget tests, while the fallback glyphs are
  // byte-stable across Windows and Linux. Goldens therefore verify layout,
  // colors and structure — not typeface shapes — which is the standard
  // trade-off for cross-platform golden determinism.
  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'));
  await lucide.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('selection pill renders in light, sepia and dark themes', (
    tester,
  ) async {
    await loadGoldenFonts();
    tester.view.physicalSize = const Size(720, 720);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    const themes = [
      ('light', ReaderThemeTokens.light),
      ('sepia', ReaderThemeTokens.sepia),
      ('dark', ReaderThemeTokens.dark),
    ];

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Inter', useMaterial3: true),
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (_, tokens) in themes) ...[
                  Container(
                    width: 340,
                    color: tokens.background,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Center(
                      child: SelectionBookmarkPill(
                        label: 'В закладки',
                        tokens: tokens,
                        onTap: () {},
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/selection_pill_themes.png'),
    );
  });
}
