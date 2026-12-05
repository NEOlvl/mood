import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/import/book_import_providers.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/add_book/add_book_screen.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';

void main() {
  testWidgets('import result clear button removes the selected file card', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookImportControllerProvider.overrideWith(
            _SuccessfulImportController.new,
          ),
        ],
        child: MaterialApp(
          theme: MoodThemeFactory.resolve(
            themeId: 'powder-rose',
            brightness: Brightness.light,
          ),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AddBookScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('paper-houses.epub'), findsOneWidget);
    expect(find.byKey(const Key('import-clear-result')), findsOneWidget);

    await tester.tap(find.byKey(const Key('import-clear-result')));
    await tester.pump();

    expect(find.text('paper-houses.epub'), findsNothing);
    expect(find.byKey(const Key('import-clear-result')), findsNothing);
    expect(find.text('Загрузите файл книги'), findsOneWidget);
  });
}

class _SuccessfulImportController extends BookImportController {
  @override
  BookImportState build() {
    return const BookImportState(
      status: BookImportUiStatus.success,
      fileName: 'paper-houses.epub',
      progress: 1,
    );
  }
}
