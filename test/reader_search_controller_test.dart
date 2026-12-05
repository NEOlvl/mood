import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/reader/reader_search_sheet.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

void main() {
  group('ReaderSearchController', () {
    test('reset clears query, items and flags', () async {
      final cancelled = <bool>[];
      final controller = ReaderSearchController(
        startSearch: (_) async {},
        cancelSearch: () async => cancelled.add(true),
      );
      addTearDown(controller.dispose);

      controller.setQuery('abc');
      controller.addBatch(const [
        SearchUiItem(
          target: 'x',
          pre: 'p',
          match: 'm',
          post: 'q',
          chapterTitle: 'c',
        ),
      ]);
      controller.markDone(capped: true);
      expect(controller.query, 'abc');
      expect(controller.items, isNotEmpty);
      expect(controller.done, isTrue);

      controller.reset();

      expect(controller.query, isEmpty);
      expect(controller.items, isEmpty);
      expect(controller.done, isFalse);
      expect(controller.capped, isFalse);
      expect(controller.searching, isFalse);
      expect(controller.tooShort, isFalse);
    });

    test('reset cancels a pending debounced search', () async {
      final started = <String>[];
      final controller = ReaderSearchController(
        startSearch: (query) async => started.add(query),
        cancelSearch: () async {},
      );
      addTearDown(controller.dispose);

      controller.setQuery('abc');
      controller.reset();

      // let the 300ms debounce fire if it was not cancelled
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(started, isEmpty);
    });

    testWidgets('clear button appears after typing and clears the query', (
      tester,
    ) async {
      final controller = ReaderSearchController(
        startSearch: (_) async {},
        cancelSearch: () async {},
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ReaderSearchSheet(
              controller: controller,
              tokens: ReaderThemeTokens.forKind(ReaderThemeKind.light),
              onJump: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('search-clear')), findsNothing);

      await tester.enterText(find.byKey(const Key('search-field')), 'abc');
      await tester.pump();

      expect(find.byKey(const Key('search-clear')), findsOneWidget);

      await tester.tap(find.byKey(const Key('search-clear')));
      await tester.pump();

      expect(controller.query, isEmpty);
      expect(find.byKey(const Key('search-clear')), findsNothing);
    });

    test('close does not clear the session (return-bar flow)', () async {
      final controller = ReaderSearchController(
        startSearch: (_) async {},
        cancelSearch: () async {},
      );
      addTearDown(controller.dispose);

      controller.setQuery('abc');
      controller.addBatch(const [
        SearchUiItem(
          target: 'x',
          pre: 'p',
          match: 'm',
          post: 'q',
          chapterTitle: 'c',
        ),
      ]);
      await controller.close();

      expect(controller.query, 'abc');
      expect(controller.items, isNotEmpty);
    });
  });
}
