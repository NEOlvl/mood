// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ru')];

  /// Название приложения
  ///
  /// In ru, this message translates to:
  /// **'Mood'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In ru, this message translates to:
  /// **'Главная'**
  String get navHome;

  /// No description provided for @navFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Избранное'**
  String get navFavorites;

  /// No description provided for @navBookmarks.
  ///
  /// In ru, this message translates to:
  /// **'Закладки'**
  String get navBookmarks;

  /// No description provided for @navSettings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get navSettings;

  /// No description provided for @navigationLabel.
  ///
  /// In ru, this message translates to:
  /// **'Основная навигация'**
  String get navigationLabel;

  /// No description provided for @libraryTitle.
  ///
  /// In ru, this message translates to:
  /// **'Библиотека'**
  String get libraryTitle;

  /// No description provided for @searchLibraryHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск по библиотеке…'**
  String get searchLibraryHint;

  /// No description provided for @searchResultsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Результаты поиска'**
  String get searchResultsTitle;

  /// No description provided for @allBooksTitle.
  ///
  /// In ru, this message translates to:
  /// **'Все книги'**
  String get allBooksTitle;

  /// No description provided for @continueReadingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить чтение'**
  String get continueReadingTitle;

  /// No description provided for @recentBooksTitle.
  ///
  /// In ru, this message translates to:
  /// **'Недавние'**
  String get recentBooksTitle;

  /// No description provided for @readAction.
  ///
  /// In ru, this message translates to:
  /// **'Читать'**
  String get readAction;

  /// No description provided for @pageOf.
  ///
  /// In ru, this message translates to:
  /// **'Стр. {current} из {total}'**
  String pageOf(int current, int total);

  /// No description provided for @pageOfChapter.
  ///
  /// In ru, this message translates to:
  /// **'Стр. {current} из {total} · глава {chapter}'**
  String pageOfChapter(int current, int total, int chapter);

  /// No description provided for @readerPageOfChapter.
  ///
  /// In ru, this message translates to:
  /// **'Стр. {current} из {total} · {chapterCurrent}/{chapterTotal} в главе'**
  String readerPageOfChapter(
    int current,
    int total,
    int chapterCurrent,
    int chapterTotal,
  );

  /// No description provided for @readingProgressLabel.
  ///
  /// In ru, this message translates to:
  /// **'Прочитано {percent}'**
  String readingProgressLabel(String percent);

  /// No description provided for @addBook.
  ///
  /// In ru, this message translates to:
  /// **'Добавить книгу'**
  String get addBook;

  /// No description provided for @addBookDropTitle.
  ///
  /// In ru, this message translates to:
  /// **'Загрузите файл книги'**
  String get addBookDropTitle;

  /// No description provided for @addBookFormats.
  ///
  /// In ru, this message translates to:
  /// **'EPUB, FB2, PDF или TXT'**
  String get addBookFormats;

  /// No description provided for @chooseFile.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать файл'**
  String get chooseFile;

  /// No description provided for @addBookSupportMessage.
  ///
  /// In ru, this message translates to:
  /// **'Файл будет сохранён в локальную библиотеку. Для одинаковых книг проверяется hash, чтобы не создавать дубликаты.'**
  String get addBookSupportMessage;

  /// No description provided for @openingFilePicker.
  ///
  /// In ru, this message translates to:
  /// **'Открываем выбор файла…'**
  String get openingFilePicker;

  /// No description provided for @bookFileFallbackName.
  ///
  /// In ru, this message translates to:
  /// **'Файл книги'**
  String get bookFileFallbackName;

  /// No description provided for @importingBook.
  ///
  /// In ru, this message translates to:
  /// **'Импорт и разбор файла…'**
  String get importingBook;

  /// No description provided for @importFailedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось импортировать книгу'**
  String get importFailedTitle;

  /// No description provided for @bookAddedToast.
  ///
  /// In ru, this message translates to:
  /// **'Книга добавлена в библиотеку'**
  String get bookAddedToast;

  /// No description provided for @bookDuplicateToast.
  ///
  /// In ru, this message translates to:
  /// **'Эта книга уже есть в библиотеке'**
  String get bookDuplicateToast;

  /// No description provided for @openBook.
  ///
  /// In ru, this message translates to:
  /// **'Открыть книгу'**
  String get openBook;

  /// No description provided for @openExistingBook.
  ///
  /// In ru, this message translates to:
  /// **'Открыть существующую'**
  String get openExistingBook;

  /// No description provided for @tryAgain.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать другой файл'**
  String get tryAgain;

  /// No description provided for @importUnsupportedError.
  ///
  /// In ru, this message translates to:
  /// **'Формат не поддерживается. Выберите EPUB, FB2, PDF или TXT.'**
  String get importUnsupportedError;

  /// No description provided for @importCorruptedError.
  ///
  /// In ru, this message translates to:
  /// **'Файл повреждён или не является книгой выбранного формата.'**
  String get importCorruptedError;

  /// No description provided for @importDrmError.
  ///
  /// In ru, this message translates to:
  /// **'Книга защищена DRM и не может быть импортирована.'**
  String get importDrmError;

  /// No description provided for @importCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Импорт отменён.'**
  String get importCancelled;

  /// No description provided for @importIoError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось прочитать выбранный файл.'**
  String get importIoError;

  /// No description provided for @emptyLibraryTitle.
  ///
  /// In ru, this message translates to:
  /// **'В библиотеке пока пусто'**
  String get emptyLibraryTitle;

  /// No description provided for @emptyLibraryMessage.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте первую книгу, чтобы она появилась на главной полке.'**
  String get emptyLibraryMessage;

  /// No description provided for @emptyLibraryAction.
  ///
  /// In ru, this message translates to:
  /// **'Добавить книгу'**
  String get emptyLibraryAction;

  /// No description provided for @nothingFoundTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get nothingFoundTitle;

  /// No description provided for @nothingFoundMessage.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте изменить запрос или искать по автору.'**
  String get nothingFoundMessage;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'В избранном пока пусто'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptyMessage.
  ///
  /// In ru, this message translates to:
  /// **'Отмечайте книги сердцем, чтобы быстро возвращаться к ним.'**
  String get favoritesEmptyMessage;

  /// No description provided for @bookmarksEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет закладок'**
  String get bookmarksEmptyTitle;

  /// No description provided for @bookmarksEmptyMessage.
  ///
  /// In ru, this message translates to:
  /// **'Откройте книгу, выделите фрагмент текста и сохраните его с заметкой.'**
  String get bookmarksEmptyMessage;

  /// No description provided for @bookmarkFallbackTitle.
  ///
  /// In ru, this message translates to:
  /// **'Закладка'**
  String get bookmarkFallbackTitle;

  /// No description provided for @bookmarkCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} закладка} few{{count} закладки} many{{count} закладок} other{{count} закладки}}'**
  String bookmarkCount(int count);

  /// No description provided for @chapterShort.
  ///
  /// In ru, this message translates to:
  /// **'гл. {chapter}'**
  String chapterShort(int chapter);

  /// No description provided for @chapterLabel.
  ///
  /// In ru, this message translates to:
  /// **'Глава {chapter}'**
  String chapterLabel(int chapter);

  /// No description provided for @pageShort.
  ///
  /// In ru, this message translates to:
  /// **'стр. {page}'**
  String pageShort(int page);

  /// No description provided for @noteLabel.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get noteLabel;

  /// No description provided for @editBookmark.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать закладку'**
  String get editBookmark;

  /// No description provided for @settingsThemes.
  ///
  /// In ru, this message translates to:
  /// **'Темы'**
  String get settingsThemes;

  /// No description provided for @settingsStorage.
  ///
  /// In ru, this message translates to:
  /// **'Хранилище и импорт'**
  String get settingsStorage;

  /// No description provided for @settingsStorageSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Резервная копия и занятое место'**
  String get settingsStorageSubtitle;

  /// No description provided for @settingsAbout.
  ///
  /// In ru, this message translates to:
  /// **'О приложении'**
  String get settingsAbout;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Версия и лицензии'**
  String get settingsAboutSubtitle;

  /// No description provided for @bookPageTitle.
  ///
  /// In ru, this message translates to:
  /// **'Книга'**
  String get bookPageTitle;

  /// No description provided for @bookNotFoundTitle.
  ///
  /// In ru, this message translates to:
  /// **'Книга не найдена'**
  String get bookNotFoundTitle;

  /// No description provided for @bookNotFoundMessage.
  ///
  /// In ru, this message translates to:
  /// **'Возможно, файл был удалён из библиотеки.'**
  String get bookNotFoundMessage;

  /// No description provided for @addToFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Добавить в избранное'**
  String get addToFavorites;

  /// No description provided for @removeFromFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Убрать из избранного'**
  String get removeFromFavorites;

  /// No description provided for @bookBookmarksTitle.
  ///
  /// In ru, this message translates to:
  /// **'Закладки'**
  String get bookBookmarksTitle;

  /// No description provided for @bookBookmarksEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Закладок пока нет'**
  String get bookBookmarksEmptyTitle;

  /// No description provided for @bookBookmarksEmptyMessage.
  ///
  /// In ru, this message translates to:
  /// **'Сохранённая в читалке закладка появится здесь.'**
  String get bookBookmarksEmptyMessage;

  /// No description provided for @myRatingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Моя оценка'**
  String get myRatingTitle;

  /// No description provided for @ratePrompt.
  ///
  /// In ru, this message translates to:
  /// **'Оцените, когда захотите'**
  String get ratePrompt;

  /// No description provided for @ratingValue.
  ///
  /// In ru, this message translates to:
  /// **'Оценка: {rating} из 5'**
  String ratingValue(int rating);

  /// No description provided for @ratingControlLabel.
  ///
  /// In ru, this message translates to:
  /// **'Оценка {rating} из 5'**
  String ratingControlLabel(int rating);

  /// No description provided for @loadErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить данные'**
  String get loadErrorTitle;

  /// No description provided for @routeErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Экран не найден'**
  String get routeErrorTitle;

  /// No description provided for @readerStageComingSoon.
  ///
  /// In ru, this message translates to:
  /// **'Читалка появится на следующих этапах'**
  String get readerStageComingSoon;

  /// No description provided for @importStageComingSoon.
  ///
  /// In ru, this message translates to:
  /// **'Импорт файлов появится на этапе 2'**
  String get importStageComingSoon;

  /// No description provided for @bookmarkEditComingSoon.
  ///
  /// In ru, this message translates to:
  /// **'Редактирование закладок появится позже'**
  String get bookmarkEditComingSoon;

  /// No description provided for @bootstrapHeadline.
  ///
  /// In ru, this message translates to:
  /// **'Фундамент приложения готов'**
  String get bootstrapHeadline;

  /// No description provided for @bootstrapMessage.
  ///
  /// In ru, this message translates to:
  /// **'Структура, темы, локализация и база данных подготовлены для следующих этапов.'**
  String get bootstrapMessage;

  /// No description provided for @bootstrapBadge.
  ///
  /// In ru, this message translates to:
  /// **'Этап 0'**
  String get bootstrapBadge;

  /// No description provided for @readerQuickBookmarkTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Быстрая закладка'**
  String get readerQuickBookmarkTooltip;

  /// No description provided for @readerBookmarkComingSoon.
  ///
  /// In ru, this message translates to:
  /// **'Закладки появятся на следующих этапах'**
  String get readerBookmarkComingSoon;

  /// No description provided for @readerOpenErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть книгу'**
  String get readerOpenErrorTitle;

  /// No description provided for @readerOpenErrorMessage.
  ///
  /// In ru, this message translates to:
  /// **'Файл книги недоступен или повреждён. Переимпортируйте книгу.'**
  String get readerOpenErrorMessage;

  /// No description provided for @readerOpeningLabel.
  ///
  /// In ru, this message translates to:
  /// **'Открываем книгу…'**
  String get readerOpeningLabel;

  /// No description provided for @readingProgressSliderLabel.
  ///
  /// In ru, this message translates to:
  /// **'Прогресс чтения'**
  String get readingProgressSliderLabel;

  /// No description provided for @readerProgressPercent.
  ///
  /// In ru, this message translates to:
  /// **'{percent}%'**
  String readerProgressPercent(int percent);

  /// No description provided for @readerPreviousPageLabel.
  ///
  /// In ru, this message translates to:
  /// **'Предыдущая страница'**
  String get readerPreviousPageLabel;

  /// No description provided for @readerNextPageLabel.
  ///
  /// In ru, this message translates to:
  /// **'Следующая страница'**
  String get readerNextPageLabel;

  /// No description provided for @readerTocTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оглавление'**
  String get readerTocTitle;

  /// No description provided for @readerTocEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В этой книге нет оглавления'**
  String get readerTocEmpty;

  /// No description provided for @readerViewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оформление'**
  String get readerViewTitle;

  /// No description provided for @readerTocLabel.
  ///
  /// In ru, this message translates to:
  /// **'Оглавление'**
  String get readerTocLabel;

  /// No description provided for @readerViewLabel.
  ///
  /// In ru, this message translates to:
  /// **'Вид'**
  String get readerViewLabel;

  /// No description provided for @readerSearchLabel.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get readerSearchLabel;

  /// No description provided for @readerBookmarksLabel.
  ///
  /// In ru, this message translates to:
  /// **'Закладки'**
  String get readerBookmarksLabel;

  /// No description provided for @readerFontSizeLabel.
  ///
  /// In ru, this message translates to:
  /// **'Размер шрифта'**
  String get readerFontSizeLabel;

  /// No description provided for @readerFontFamilyLabel.
  ///
  /// In ru, this message translates to:
  /// **'Гарнитура'**
  String get readerFontFamilyLabel;

  /// No description provided for @readerFontSystemLabel.
  ///
  /// In ru, this message translates to:
  /// **'Системный'**
  String get readerFontSystemLabel;

  /// No description provided for @readerThemeLabel.
  ///
  /// In ru, this message translates to:
  /// **'Тема чтения'**
  String get readerThemeLabel;

  /// No description provided for @readerThemeLight.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get readerThemeLight;

  /// No description provided for @readerThemeSepia.
  ///
  /// In ru, this message translates to:
  /// **'Сепия'**
  String get readerThemeSepia;

  /// No description provided for @readerThemeDark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get readerThemeDark;

  /// No description provided for @readerLineHeightLabel.
  ///
  /// In ru, this message translates to:
  /// **'Интерлиньяж'**
  String get readerLineHeightLabel;

  /// No description provided for @readerLineHeightTight.
  ///
  /// In ru, this message translates to:
  /// **'Плотно'**
  String get readerLineHeightTight;

  /// No description provided for @readerLineHeightNormal.
  ///
  /// In ru, this message translates to:
  /// **'Обычно'**
  String get readerLineHeightNormal;

  /// No description provided for @readerLineHeightLoose.
  ///
  /// In ru, this message translates to:
  /// **'Свободно'**
  String get readerLineHeightLoose;

  /// No description provided for @readerReadingModeLabel.
  ///
  /// In ru, this message translates to:
  /// **'Режим чтения'**
  String get readerReadingModeLabel;

  /// No description provided for @readerReadingModePages.
  ///
  /// In ru, this message translates to:
  /// **'Страницы'**
  String get readerReadingModePages;

  /// No description provided for @readerReadingModeScroll.
  ///
  /// In ru, this message translates to:
  /// **'Прокрутка'**
  String get readerReadingModeScroll;

  /// No description provided for @readerSelectionBookmarkButton.
  ///
  /// In ru, this message translates to:
  /// **'В закладки'**
  String get readerSelectionBookmarkButton;

  /// No description provided for @readerNewBookmarkTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новая закладка'**
  String get readerNewBookmarkTitle;

  /// No description provided for @bookmarkTitleFieldLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название закладки'**
  String get bookmarkTitleFieldLabel;

  /// No description provided for @bookmarkTitleFieldHint.
  ///
  /// In ru, this message translates to:
  /// **'Например: Важная мысль'**
  String get bookmarkTitleFieldHint;

  /// No description provided for @bookmarkNoteFieldLabel.
  ///
  /// In ru, this message translates to:
  /// **'Личная заметка'**
  String get bookmarkNoteFieldLabel;

  /// No description provided for @bookmarkNoteFieldHint.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте комментарий, мысль или впечатление'**
  String get bookmarkNoteFieldHint;

  /// No description provided for @bookmarkColorFieldLabel.
  ///
  /// In ru, this message translates to:
  /// **'Цвет выделения'**
  String get bookmarkColorFieldLabel;

  /// No description provided for @bookmarkColorBlack.
  ///
  /// In ru, this message translates to:
  /// **'Чёрный'**
  String get bookmarkColorBlack;

  /// No description provided for @bookmarkColorCopper.
  ///
  /// In ru, this message translates to:
  /// **'Медный'**
  String get bookmarkColorCopper;

  /// No description provided for @bookmarkColorPink.
  ///
  /// In ru, this message translates to:
  /// **'Розовый'**
  String get bookmarkColorPink;

  /// No description provided for @bookmarkColorTan.
  ///
  /// In ru, this message translates to:
  /// **'Песочный'**
  String get bookmarkColorTan;

  /// No description provided for @bookmarkColorBlush.
  ///
  /// In ru, this message translates to:
  /// **'Пудровый'**
  String get bookmarkColorBlush;

  /// No description provided for @bookmarkColorVanilla.
  ///
  /// In ru, this message translates to:
  /// **'Ванильный'**
  String get bookmarkColorVanilla;

  /// No description provided for @bookmarkColorGreen.
  ///
  /// In ru, this message translates to:
  /// **'Зелёный'**
  String get bookmarkColorGreen;

  /// No description provided for @bookmarkColorMint.
  ///
  /// In ru, this message translates to:
  /// **'Мятный'**
  String get bookmarkColorMint;

  /// No description provided for @cancelButton.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancelButton;

  /// No description provided for @saveButton.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get saveButton;

  /// No description provided for @deleteBookmarkButton.
  ///
  /// In ru, this message translates to:
  /// **'Удалить закладку'**
  String get deleteBookmarkButton;

  /// No description provided for @deleteBookmarkArmed.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите ещё раз, чтобы удалить'**
  String get deleteBookmarkArmed;

  /// No description provided for @bookmarkSavedToast.
  ///
  /// In ru, this message translates to:
  /// **'Закладка сохранена'**
  String get bookmarkSavedToast;

  /// No description provided for @bookmarkUpdatedToast.
  ///
  /// In ru, this message translates to:
  /// **'Закладка обновлена'**
  String get bookmarkUpdatedToast;

  /// No description provided for @bookmarkDeletedToast.
  ///
  /// In ru, this message translates to:
  /// **'Закладка удалена'**
  String get bookmarkDeletedToast;

  /// No description provided for @selectTextFirstToast.
  ///
  /// In ru, this message translates to:
  /// **'Сначала выделите фрагмент текста'**
  String get selectTextFirstToast;

  /// No description provided for @readerBookmarksEmptyChapter.
  ///
  /// In ru, this message translates to:
  /// **'В этой главе пока нет закладок. Выделите текст, чтобы добавить первую.'**
  String get readerBookmarksEmptyChapter;

  /// No description provided for @readerBookmarksPanelTitle.
  ///
  /// In ru, this message translates to:
  /// **'Закладки · глава {chapter}'**
  String readerBookmarksPanelTitle(int chapter);

  /// No description provided for @pageBookmarkAddedToast.
  ///
  /// In ru, this message translates to:
  /// **'Страница добавлена в закладки'**
  String get pageBookmarkAddedToast;

  /// No description provided for @pageBookmarkRemovedToast.
  ///
  /// In ru, this message translates to:
  /// **'Закладка страницы удалена'**
  String get pageBookmarkRemovedToast;

  /// No description provided for @bookmarkNotFoundToast.
  ///
  /// In ru, this message translates to:
  /// **'Закладка не найдена'**
  String get bookmarkNotFoundToast;

  /// No description provided for @continueAction.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get continueAction;

  /// No description provided for @continueMetaChapterPage.
  ///
  /// In ru, this message translates to:
  /// **'Глава {chapter}, стр. {page}'**
  String continueMetaChapterPage(int chapter, int page);

  /// No description provided for @continueMetaChapter.
  ///
  /// In ru, this message translates to:
  /// **'Глава {chapter}'**
  String continueMetaChapter(int chapter);

  /// No description provided for @continueMetaStart.
  ///
  /// In ru, this message translates to:
  /// **'Начать чтение'**
  String get continueMetaStart;

  /// No description provided for @bookEmptyToast.
  ///
  /// In ru, this message translates to:
  /// **'Эта книга пока пустая'**
  String get bookEmptyToast;

  /// No description provided for @addedToFavoritesToast.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено в избранное'**
  String get addedToFavoritesToast;

  /// No description provided for @removedFromFavoritesToast.
  ///
  /// In ru, this message translates to:
  /// **'Убрано из избранного'**
  String get removedFromFavoritesToast;

  /// No description provided for @editBookTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Изменить книгу'**
  String get editBookTooltip;

  /// No description provided for @editBookTitle.
  ///
  /// In ru, this message translates to:
  /// **'Изменить книгу'**
  String get editBookTitle;

  /// No description provided for @bookTitleFieldLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get bookTitleFieldLabel;

  /// No description provided for @bookTitleFieldHint.
  ///
  /// In ru, this message translates to:
  /// **'Название книги'**
  String get bookTitleFieldHint;

  /// No description provided for @bookAuthorFieldLabel.
  ///
  /// In ru, this message translates to:
  /// **'Автор'**
  String get bookAuthorFieldLabel;

  /// No description provided for @bookAuthorFieldHint.
  ///
  /// In ru, this message translates to:
  /// **'Автор книги'**
  String get bookAuthorFieldHint;

  /// No description provided for @bookCoverSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Обложка'**
  String get bookCoverSectionTitle;

  /// No description provided for @chooseCoverButton.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать обложку'**
  String get chooseCoverButton;

  /// No description provided for @removeCoverButton.
  ///
  /// In ru, this message translates to:
  /// **'Убрать обложку'**
  String get removeCoverButton;

  /// No description provided for @bookTitleRequiredError.
  ///
  /// In ru, this message translates to:
  /// **'Введите название книги'**
  String get bookTitleRequiredError;

  /// No description provided for @bookUpdatedToast.
  ///
  /// In ru, this message translates to:
  /// **'Книга обновлена'**
  String get bookUpdatedToast;

  /// No description provided for @bookEditSaveErrorToast.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить изменения'**
  String get bookEditSaveErrorToast;

  /// No description provided for @invalidCoverTypeToast.
  ///
  /// In ru, this message translates to:
  /// **'Выберите изображение PNG или JPEG'**
  String get invalidCoverTypeToast;

  /// No description provided for @cropCoverTitle.
  ///
  /// In ru, this message translates to:
  /// **'Кадрирование обложки'**
  String get cropCoverTitle;

  /// No description provided for @cropCoverHint.
  ///
  /// In ru, this message translates to:
  /// **'Перетащите или масштабируйте изображение, чтобы выбрать фрагмент 2:3'**
  String get cropCoverHint;

  /// No description provided for @cropCoverApplyButton.
  ///
  /// In ru, this message translates to:
  /// **'Применить'**
  String get cropCoverApplyButton;

  /// No description provided for @cropCoverErrorToast.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось кадрировать изображение'**
  String get cropCoverErrorToast;

  /// No description provided for @deleteBookTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Удалить книгу'**
  String get deleteBookTooltip;

  /// No description provided for @deleteBookConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Удалить книгу?'**
  String get deleteBookConfirmTitle;

  /// No description provided for @deleteBookConfirmMessage.
  ///
  /// In ru, this message translates to:
  /// **'Она переместится в корзину'**
  String get deleteBookConfirmMessage;

  /// No description provided for @deleteBookConfirmAction.
  ///
  /// In ru, this message translates to:
  /// **'В корзину'**
  String get deleteBookConfirmAction;

  /// No description provided for @bookMovedToTrashToast.
  ///
  /// In ru, this message translates to:
  /// **'Книга перемещена в корзину'**
  String get bookMovedToTrashToast;

  /// No description provided for @settingsTrash.
  ///
  /// In ru, this message translates to:
  /// **'Корзина'**
  String get settingsTrash;

  /// No description provided for @trashEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Корзина пуста'**
  String get trashEmptyTitle;

  /// No description provided for @trashEmptyMessage.
  ///
  /// In ru, this message translates to:
  /// **'Удалённые книги появятся здесь, и их можно будет восстановить.'**
  String get trashEmptyMessage;

  /// No description provided for @trashDeletedAt.
  ///
  /// In ru, this message translates to:
  /// **'Удалена {date}'**
  String trashDeletedAt(String date);

  /// No description provided for @restoreBookAction.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить'**
  String get restoreBookAction;

  /// No description provided for @deleteForeverAction.
  ///
  /// In ru, this message translates to:
  /// **'Удалить навсегда'**
  String get deleteForeverAction;

  /// No description provided for @deleteForeverConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Удалить навсегда?'**
  String get deleteForeverConfirmTitle;

  /// No description provided for @deleteForeverConfirmMessage.
  ///
  /// In ru, this message translates to:
  /// **'Это действие необратимо'**
  String get deleteForeverConfirmMessage;

  /// No description provided for @bookRestoredToast.
  ///
  /// In ru, this message translates to:
  /// **'Книга восстановлена'**
  String get bookRestoredToast;

  /// No description provided for @bookDeletedForeverToast.
  ///
  /// In ru, this message translates to:
  /// **'Книга удалена навсегда'**
  String get bookDeletedForeverToast;

  /// No description provided for @pagesCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} страница} few{{count} страницы} many{{count} страниц} other{{count} страницы}}'**
  String pagesCount(int count);

  /// No description provided for @percentValue.
  ///
  /// In ru, this message translates to:
  /// **'{percent}%'**
  String percentValue(int percent);

  /// No description provided for @readingProgressSemantic.
  ///
  /// In ru, this message translates to:
  /// **'Прогресс чтения'**
  String get readingProgressSemantic;

  /// No description provided for @ratePromptTitle.
  ///
  /// In ru, this message translates to:
  /// **'Как вам книга?'**
  String get ratePromptTitle;

  /// No description provided for @ratingTitle1.
  ///
  /// In ru, this message translates to:
  /// **'Не моя история'**
  String get ratingTitle1;

  /// No description provided for @ratingSubtitle1.
  ///
  /// In ru, this message translates to:
  /// **'Бывает, и это нормально'**
  String get ratingSubtitle1;

  /// No description provided for @ratingTitle2.
  ///
  /// In ru, this message translates to:
  /// **'Прошла мимо'**
  String get ratingTitle2;

  /// No description provided for @ratingSubtitle2.
  ///
  /// In ru, this message translates to:
  /// **'Пролистал и пошёл дальше'**
  String get ratingSubtitle2;

  /// No description provided for @ratingTitle3.
  ///
  /// In ru, this message translates to:
  /// **'Приятное знакомство'**
  String get ratingTitle3;

  /// No description provided for @ratingSubtitle3.
  ///
  /// In ru, this message translates to:
  /// **'Хорошо провёл вечер'**
  String get ratingSubtitle3;

  /// No description provided for @ratingTitle4.
  ///
  /// In ru, this message translates to:
  /// **'Тепло на душе'**
  String get ratingTitle4;

  /// No description provided for @ratingSubtitle4.
  ///
  /// In ru, this message translates to:
  /// **'Хочется рассказать друзьям'**
  String get ratingSubtitle4;

  /// No description provided for @ratingTitle5.
  ///
  /// In ru, this message translates to:
  /// **'Книга на всю жизнь'**
  String get ratingTitle5;

  /// No description provided for @ratingSubtitle5.
  ///
  /// In ru, this message translates to:
  /// **'Буду возвращаться'**
  String get ratingSubtitle5;

  /// No description provided for @ratingOptionLabel.
  ///
  /// In ru, this message translates to:
  /// **'Оценка {rating}: {title}'**
  String ratingOptionLabel(int rating, String title);

  /// No description provided for @bestQuotesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Лучшие цитаты'**
  String get bestQuotesTitle;

  /// No description provided for @bestQuotesCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} из {max}'**
  String bestQuotesCount(int count, int max);

  /// No description provided for @bestQuotesEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Сохраните закладку в читалке, и её можно будет вынести сюда'**
  String get bestQuotesEmpty;

  /// No description provided for @quotePickerOpen.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать из закладок'**
  String get quotePickerOpen;

  /// No description provided for @quotePickerCounter.
  ///
  /// In ru, this message translates to:
  /// **'Отмечено {count} из {max}'**
  String quotePickerCounter(int count, int max);

  /// No description provided for @quotePickerEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В этой книге пока нет сохранённых закладок'**
  String get quotePickerEmpty;

  /// No description provided for @quotePickerEmptyFragments.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет закладок с фрагментами — выделите текст в читалке'**
  String get quotePickerEmptyFragments;

  /// No description provided for @quoteLimitToast.
  ///
  /// In ru, this message translates to:
  /// **'Можно выбрать не больше трёх цитат'**
  String get quoteLimitToast;

  /// No description provided for @removeQuoteTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Убрать цитату'**
  String get removeQuoteTooltip;

  /// No description provided for @doneButton.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get doneButton;

  /// No description provided for @chapterLabelTitled.
  ///
  /// In ru, this message translates to:
  /// **'Глава {chapter} · {title}'**
  String chapterLabelTitled(int chapter, String title);

  /// No description provided for @bookEmptyMeta.
  ///
  /// In ru, this message translates to:
  /// **'В этой книге пока нет страниц'**
  String get bookEmptyMeta;

  /// No description provided for @pdfNoOutlineState.
  ///
  /// In ru, this message translates to:
  /// **'В этом PDF нет оглавления'**
  String get pdfNoOutlineState;

  /// No description provided for @pdfScanNoTextToast.
  ///
  /// In ru, this message translates to:
  /// **'Это скан без текстового слоя — поиск выполняется через OCR'**
  String get pdfScanNoTextToast;

  /// No description provided for @settingsThemesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Темы'**
  String get settingsThemesTitle;

  /// No description provided for @settingsThemesAppSection.
  ///
  /// In ru, this message translates to:
  /// **'Тема приложения'**
  String get settingsThemesAppSection;

  /// No description provided for @settingsThemeModeLight.
  ///
  /// In ru, this message translates to:
  /// **'Светлый'**
  String get settingsThemeModeLight;

  /// No description provided for @settingsThemeModeDark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмный'**
  String get settingsThemeModeDark;

  /// No description provided for @settingsThemesReaderSection.
  ///
  /// In ru, this message translates to:
  /// **'Тема чтения'**
  String get settingsThemesReaderSection;

  /// No description provided for @settingsThemesIconSection.
  ///
  /// In ru, this message translates to:
  /// **'Иконка приложения'**
  String get settingsThemesIconSection;

  /// No description provided for @settingsIconDefault.
  ///
  /// In ru, this message translates to:
  /// **'Основная'**
  String get settingsIconDefault;

  /// No description provided for @settingsIconPowderAlt.
  ///
  /// In ru, this message translates to:
  /// **'Пудровая'**
  String get settingsIconPowderAlt;

  /// No description provided for @settingsIconLight.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get settingsIconLight;

  /// No description provided for @settingsIconDark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get settingsIconDark;

  /// No description provided for @settingsIconSoon.
  ///
  /// In ru, this message translates to:
  /// **'Скоро'**
  String get settingsIconSoon;

  /// No description provided for @settingsIconNote.
  ///
  /// In ru, this message translates to:
  /// **'Иконка на домашнем экране обновляется в течение нескольких секунд'**
  String get settingsIconNote;

  /// No description provided for @settingsMoreThemesSoon.
  ///
  /// In ru, this message translates to:
  /// **'Скоро больше тем'**
  String get settingsMoreThemesSoon;

  /// No description provided for @settingsPowderRose.
  ///
  /// In ru, this message translates to:
  /// **'Розовая'**
  String get settingsPowderRose;

  /// No description provided for @settingsPowderRoseNote.
  ///
  /// In ru, this message translates to:
  /// **'Тёплая розовая тема по умолчанию'**
  String get settingsPowderRoseNote;

  /// No description provided for @settingsIceTheme.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get settingsIceTheme;

  /// No description provided for @settingsIceThemeNote.
  ///
  /// In ru, this message translates to:
  /// **'Нейтральная холодная светлая тема с медным акцентом'**
  String get settingsIceThemeNote;

  /// No description provided for @settingsBlueNightTheme.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get settingsBlueNightTheme;

  /// No description provided for @settingsBlueNightThemeNote.
  ///
  /// In ru, this message translates to:
  /// **'Нейтральная глубокая тёмная тема с синевой'**
  String get settingsBlueNightThemeNote;

  /// No description provided for @settingsStorageTitle.
  ///
  /// In ru, this message translates to:
  /// **'Хранилище и импорт'**
  String get settingsStorageTitle;

  /// No description provided for @settingsStorageUsed.
  ///
  /// In ru, this message translates to:
  /// **'Занято'**
  String get settingsStorageUsed;

  /// No description provided for @settingsStorageBooks.
  ///
  /// In ru, this message translates to:
  /// **'Книги'**
  String get settingsStorageBooks;

  /// No description provided for @settingsStorageCovers.
  ///
  /// In ru, this message translates to:
  /// **'Обложки'**
  String get settingsStorageCovers;

  /// No description provided for @settingsStorageCache.
  ///
  /// In ru, this message translates to:
  /// **'Кэш'**
  String get settingsStorageCache;

  /// No description provided for @settingsStorageCalculating.
  ///
  /// In ru, this message translates to:
  /// **'Считаем…'**
  String get settingsStorageCalculating;

  /// No description provided for @settingsClearCache.
  ///
  /// In ru, this message translates to:
  /// **'Очистить кэш'**
  String get settingsClearCache;

  /// No description provided for @settingsClearCacheConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Очистить кэш?'**
  String get settingsClearCacheConfirmTitle;

  /// No description provided for @settingsClearCacheConfirmBody.
  ///
  /// In ru, this message translates to:
  /// **'Будут удалены временные файлы конвертации и импорта. Книги, обложки, закладки и прогресс не пострадают.'**
  String get settingsClearCacheConfirmBody;

  /// No description provided for @settingsClearCacheConfirmAction.
  ///
  /// In ru, this message translates to:
  /// **'Очистить'**
  String get settingsClearCacheConfirmAction;

  /// No description provided for @settingsCacheClearedToast.
  ///
  /// In ru, this message translates to:
  /// **'Освобождено {size}'**
  String settingsCacheClearedToast(Object size);

  /// No description provided for @settingsBackupExport.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт резервной копии'**
  String get settingsBackupExport;

  /// No description provided for @settingsBackupImport.
  ///
  /// In ru, this message translates to:
  /// **'Импорт резервной копии'**
  String get settingsBackupImport;

  /// No description provided for @settingsBackupNote.
  ///
  /// In ru, this message translates to:
  /// **'Копия содержит закладки, цитаты, оценки и прогресс — но не сами файлы книг.'**
  String get settingsBackupNote;

  /// No description provided for @settingsBackupExportedToast.
  ///
  /// In ru, this message translates to:
  /// **'Резервная копия сохранена'**
  String get settingsBackupExportedToast;

  /// No description provided for @settingsBackupExportCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Сохранение отменено'**
  String get settingsBackupExportCancelled;

  /// No description provided for @settingsBackupInvalidFile.
  ///
  /// In ru, this message translates to:
  /// **'Это не файл резервной копии Mood'**
  String get settingsBackupInvalidFile;

  /// No description provided for @settingsBackupNewerVersion.
  ///
  /// In ru, this message translates to:
  /// **'Копия создана в более новой версии приложения — обновите Mood'**
  String get settingsBackupNewerVersion;

  /// No description provided for @settingsBackupResultTitle.
  ///
  /// In ru, this message translates to:
  /// **'Импорт завершён'**
  String get settingsBackupResultTitle;

  /// No description provided for @settingsBackupResultBody.
  ///
  /// In ru, this message translates to:
  /// **'Импортировано закладок: {count}\nПропущено книг (не найдены в библиотеке): {skipped}'**
  String settingsBackupResultBody(Object count, Object skipped);

  /// No description provided for @settingsBackupImportError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось прочитать файл'**
  String get settingsBackupImportError;

  /// No description provided for @settingsAboutTitle.
  ///
  /// In ru, this message translates to:
  /// **'О приложении'**
  String get settingsAboutTitle;

  /// No description provided for @settingsAboutVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия {version} ({build})'**
  String settingsAboutVersion(Object build, Object version);

  /// No description provided for @settingsAboutPolicy.
  ///
  /// In ru, this message translates to:
  /// **'Политика конфиденциальности'**
  String get settingsAboutPolicy;

  /// No description provided for @settingsAboutLicenses.
  ///
  /// In ru, this message translates to:
  /// **'Лицензии открытого ПО'**
  String get settingsAboutLicenses;

  /// No description provided for @settingsPolicyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Политика конфиденциальности'**
  String get settingsPolicyTitle;

  /// No description provided for @settingsThemesEmptyNote.
  ///
  /// In ru, this message translates to:
  /// **'Оформление применяется сразу и сохраняется'**
  String get settingsThemesEmptyNote;

  /// No description provided for @closeButton.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get closeButton;

  /// No description provided for @importClearResult.
  ///
  /// In ru, this message translates to:
  /// **'Очистить выбранный файл'**
  String get importClearResult;

  /// No description provided for @confirmButton.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить'**
  String get confirmButton;

  /// No description provided for @searchFieldHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск по книге'**
  String get searchFieldHint;

  /// No description provided for @searchMinCharsHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите минимум 2 символа'**
  String get searchMinCharsHint;

  /// No description provided for @searchEmptyState.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get searchEmptyState;

  /// No description provided for @searchScanNoTextHint.
  ///
  /// In ru, this message translates to:
  /// **'Это скан: поиск выполняется через OCR и может занять больше времени'**
  String get searchScanNoTextHint;

  /// No description provided for @searchCappedNote.
  ///
  /// In ru, this message translates to:
  /// **'Показаны первые 300 результатов'**
  String get searchCappedNote;

  /// No description provided for @searchBackToResults.
  ///
  /// In ru, this message translates to:
  /// **'К результатам'**
  String get searchBackToResults;

  /// No description provided for @searchBackToOrigin.
  ///
  /// In ru, this message translates to:
  /// **'Назад к странице'**
  String get searchBackToOrigin;

  /// No description provided for @settingsThemesSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Оформление приложения и чтения'**
  String get settingsThemesSubtitle;

  /// No description provided for @searchClearButton.
  ///
  /// In ru, this message translates to:
  /// **'Очистить поиск'**
  String get searchClearButton;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
