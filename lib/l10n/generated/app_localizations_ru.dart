// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Mood';

  @override
  String get navHome => 'Главная';

  @override
  String get navFavorites => 'Избранное';

  @override
  String get navBookmarks => 'Закладки';

  @override
  String get navSettings => 'Настройки';

  @override
  String get navigationLabel => 'Основная навигация';

  @override
  String get libraryTitle => 'Библиотека';

  @override
  String get searchLibraryHint => 'Поиск по библиотеке…';

  @override
  String get searchResultsTitle => 'Результаты поиска';

  @override
  String get allBooksTitle => 'Все книги';

  @override
  String get continueReadingTitle => 'Продолжить чтение';

  @override
  String get recentBooksTitle => 'Недавние';

  @override
  String get readAction => 'Читать';

  @override
  String pageOf(int current, int total) {
    return 'Стр. $current из $total';
  }

  @override
  String pageOfChapter(int current, int total, int chapter) {
    return 'Стр. $current из $total · глава $chapter';
  }

  @override
  String readerPageOfChapter(
    int current,
    int total,
    int chapterCurrent,
    int chapterTotal,
  ) {
    return 'Стр. $current из $total · $chapterCurrent/$chapterTotal в главе';
  }

  @override
  String readingProgressLabel(String percent) {
    return 'Прочитано $percent';
  }

  @override
  String get addBook => 'Добавить книгу';

  @override
  String get addBookDropTitle => 'Загрузите файл книги';

  @override
  String get addBookFormats => 'EPUB, FB2, PDF или TXT';

  @override
  String get chooseFile => 'Выбрать файл';

  @override
  String get addBookSupportMessage =>
      'Файл будет сохранён в локальную библиотеку. Для одинаковых книг проверяется hash, чтобы не создавать дубликаты.';

  @override
  String get openingFilePicker => 'Открываем выбор файла…';

  @override
  String get bookFileFallbackName => 'Файл книги';

  @override
  String get importingBook => 'Импорт и разбор файла…';

  @override
  String get importFailedTitle => 'Не удалось импортировать книгу';

  @override
  String get bookAddedToast => 'Книга добавлена в библиотеку';

  @override
  String get bookDuplicateToast => 'Эта книга уже есть в библиотеке';

  @override
  String get openBook => 'Открыть книгу';

  @override
  String get openExistingBook => 'Открыть существующую';

  @override
  String get tryAgain => 'Выбрать другой файл';

  @override
  String get importUnsupportedError =>
      'Формат не поддерживается. Выберите EPUB, FB2, PDF или TXT.';

  @override
  String get importCorruptedError =>
      'Файл повреждён или не является книгой выбранного формата.';

  @override
  String get importDrmError =>
      'Книга защищена DRM и не может быть импортирована.';

  @override
  String get importCancelled => 'Импорт отменён.';

  @override
  String get importIoError => 'Не удалось прочитать выбранный файл.';

  @override
  String get emptyLibraryTitle => 'В библиотеке пока пусто';

  @override
  String get emptyLibraryMessage =>
      'Добавьте первую книгу, чтобы она появилась на главной полке.';

  @override
  String get emptyLibraryAction => 'Добавить книгу';

  @override
  String get nothingFoundTitle => 'Ничего не найдено';

  @override
  String get nothingFoundMessage =>
      'Попробуйте изменить запрос или искать по автору.';

  @override
  String get favoritesEmptyTitle => 'В избранном пока пусто';

  @override
  String get favoritesEmptyMessage =>
      'Отмечайте книги сердцем, чтобы быстро возвращаться к ним.';

  @override
  String get bookmarksEmptyTitle => 'Пока нет закладок';

  @override
  String get bookmarksEmptyMessage =>
      'Откройте книгу, выделите фрагмент текста и сохраните его с заметкой.';

  @override
  String get bookmarkFallbackTitle => 'Закладка';

  @override
  String bookmarkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count закладки',
      many: '$count закладок',
      few: '$count закладки',
      one: '$count закладка',
    );
    return '$_temp0';
  }

  @override
  String chapterShort(int chapter) {
    return 'гл. $chapter';
  }

  @override
  String chapterLabel(int chapter) {
    return 'Глава $chapter';
  }

  @override
  String pageShort(int page) {
    return 'стр. $page';
  }

  @override
  String get noteLabel => 'Заметка';

  @override
  String get editBookmark => 'Редактировать закладку';

  @override
  String get settingsThemes => 'Темы';

  @override
  String get settingsStorage => 'Хранилище и импорт';

  @override
  String get settingsStorageSubtitle => 'Резервная копия и занятое место';

  @override
  String get settingsAbout => 'О приложении';

  @override
  String get settingsAboutSubtitle => 'Версия и лицензии';

  @override
  String get bookPageTitle => 'Книга';

  @override
  String get bookNotFoundTitle => 'Книга не найдена';

  @override
  String get bookNotFoundMessage => 'Возможно, файл был удалён из библиотеки.';

  @override
  String get addToFavorites => 'Добавить в избранное';

  @override
  String get removeFromFavorites => 'Убрать из избранного';

  @override
  String get bookBookmarksTitle => 'Закладки';

  @override
  String get bookBookmarksEmptyTitle => 'Закладок пока нет';

  @override
  String get bookBookmarksEmptyMessage =>
      'Сохранённая в читалке закладка появится здесь.';

  @override
  String get myRatingTitle => 'Моя оценка';

  @override
  String get ratePrompt => 'Оцените, когда захотите';

  @override
  String ratingValue(int rating) {
    return 'Оценка: $rating из 5';
  }

  @override
  String ratingControlLabel(int rating) {
    return 'Оценка $rating из 5';
  }

  @override
  String get loadErrorTitle => 'Не удалось загрузить данные';

  @override
  String get routeErrorTitle => 'Экран не найден';

  @override
  String get readerStageComingSoon => 'Читалка появится на следующих этапах';

  @override
  String get importStageComingSoon => 'Импорт файлов появится на этапе 2';

  @override
  String get bookmarkEditComingSoon => 'Редактирование закладок появится позже';

  @override
  String get bootstrapHeadline => 'Фундамент приложения готов';

  @override
  String get bootstrapMessage =>
      'Структура, темы, локализация и база данных подготовлены для следующих этапов.';

  @override
  String get bootstrapBadge => 'Этап 0';

  @override
  String get readerQuickBookmarkTooltip => 'Быстрая закладка';

  @override
  String get readerBookmarkComingSoon =>
      'Закладки появятся на следующих этапах';

  @override
  String get readerOpenErrorTitle => 'Не удалось открыть книгу';

  @override
  String get readerOpenErrorMessage =>
      'Файл книги недоступен или повреждён. Переимпортируйте книгу.';

  @override
  String get readerOpeningLabel => 'Открываем книгу…';

  @override
  String get readingProgressSliderLabel => 'Прогресс чтения';

  @override
  String readerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get readerPreviousPageLabel => 'Предыдущая страница';

  @override
  String get readerNextPageLabel => 'Следующая страница';

  @override
  String get readerTocTitle => 'Оглавление';

  @override
  String get readerTocEmpty => 'В этой книге нет оглавления';

  @override
  String get readerViewTitle => 'Оформление';

  @override
  String get readerTocLabel => 'Оглавление';

  @override
  String get readerViewLabel => 'Вид';

  @override
  String get readerSearchLabel => 'Поиск';

  @override
  String get readerBookmarksLabel => 'Закладки';

  @override
  String get readerFontSizeLabel => 'Размер шрифта';

  @override
  String get readerFontFamilyLabel => 'Гарнитура';

  @override
  String get readerFontSystemLabel => 'Системный';

  @override
  String get readerThemeLabel => 'Тема чтения';

  @override
  String get readerThemeLight => 'Светлая';

  @override
  String get readerThemeSepia => 'Сепия';

  @override
  String get readerThemeDark => 'Тёмная';

  @override
  String get readerLineHeightLabel => 'Интерлиньяж';

  @override
  String get readerLineHeightTight => 'Плотно';

  @override
  String get readerLineHeightNormal => 'Обычно';

  @override
  String get readerLineHeightLoose => 'Свободно';

  @override
  String get readerReadingModeLabel => 'Режим чтения';

  @override
  String get readerReadingModePages => 'Страницы';

  @override
  String get readerReadingModeScroll => 'Прокрутка';

  @override
  String get readerSelectionBookmarkButton => 'В закладки';

  @override
  String get readerNewBookmarkTitle => 'Новая закладка';

  @override
  String get bookmarkTitleFieldLabel => 'Название закладки';

  @override
  String get bookmarkTitleFieldHint => 'Например: Важная мысль';

  @override
  String get bookmarkNoteFieldLabel => 'Личная заметка';

  @override
  String get bookmarkNoteFieldHint =>
      'Добавьте комментарий, мысль или впечатление';

  @override
  String get bookmarkColorFieldLabel => 'Цвет выделения';

  @override
  String get bookmarkColorBlack => 'Чёрный';

  @override
  String get bookmarkColorCopper => 'Медный';

  @override
  String get bookmarkColorPink => 'Розовый';

  @override
  String get bookmarkColorTan => 'Песочный';

  @override
  String get bookmarkColorBlush => 'Пудровый';

  @override
  String get bookmarkColorVanilla => 'Ванильный';

  @override
  String get bookmarkColorGreen => 'Зелёный';

  @override
  String get bookmarkColorMint => 'Мятный';

  @override
  String get cancelButton => 'Отмена';

  @override
  String get saveButton => 'Сохранить';

  @override
  String get deleteBookmarkButton => 'Удалить закладку';

  @override
  String get deleteBookmarkArmed => 'Нажмите ещё раз, чтобы удалить';

  @override
  String get bookmarkSavedToast => 'Закладка сохранена';

  @override
  String get bookmarkUpdatedToast => 'Закладка обновлена';

  @override
  String get bookmarkDeletedToast => 'Закладка удалена';

  @override
  String get selectTextFirstToast => 'Сначала выделите фрагмент текста';

  @override
  String get readerBookmarksEmptyChapter =>
      'В этой главе пока нет закладок. Выделите текст, чтобы добавить первую.';

  @override
  String readerBookmarksPanelTitle(int chapter) {
    return 'Закладки · глава $chapter';
  }

  @override
  String get pageBookmarkAddedToast => 'Страница добавлена в закладки';

  @override
  String get pageBookmarkRemovedToast => 'Закладка страницы удалена';

  @override
  String get bookmarkNotFoundToast => 'Закладка не найдена';

  @override
  String get continueAction => 'Продолжить';

  @override
  String continueMetaChapterPage(int chapter, int page) {
    return 'Глава $chapter, стр. $page';
  }

  @override
  String continueMetaChapter(int chapter) {
    return 'Глава $chapter';
  }

  @override
  String get continueMetaStart => 'Начать чтение';

  @override
  String get bookEmptyToast => 'Эта книга пока пустая';

  @override
  String get addedToFavoritesToast => 'Добавлено в избранное';

  @override
  String get removedFromFavoritesToast => 'Убрано из избранного';

  @override
  String get editBookTooltip => 'Изменить книгу';

  @override
  String get editBookTitle => 'Изменить книгу';

  @override
  String get bookTitleFieldLabel => 'Название';

  @override
  String get bookTitleFieldHint => 'Название книги';

  @override
  String get bookAuthorFieldLabel => 'Автор';

  @override
  String get bookAuthorFieldHint => 'Автор книги';

  @override
  String get bookCoverSectionTitle => 'Обложка';

  @override
  String get chooseCoverButton => 'Выбрать обложку';

  @override
  String get removeCoverButton => 'Убрать обложку';

  @override
  String get bookTitleRequiredError => 'Введите название книги';

  @override
  String get bookUpdatedToast => 'Книга обновлена';

  @override
  String get bookEditSaveErrorToast => 'Не удалось сохранить изменения';

  @override
  String get invalidCoverTypeToast => 'Выберите изображение PNG или JPEG';

  @override
  String get cropCoverTitle => 'Кадрирование обложки';

  @override
  String get cropCoverHint =>
      'Перетащите или масштабируйте изображение, чтобы выбрать фрагмент 2:3';

  @override
  String get cropCoverApplyButton => 'Применить';

  @override
  String get cropCoverErrorToast => 'Не удалось кадрировать изображение';

  @override
  String get deleteBookTooltip => 'Удалить книгу';

  @override
  String get deleteBookConfirmTitle => 'Удалить книгу?';

  @override
  String get deleteBookConfirmMessage => 'Она переместится в корзину';

  @override
  String get deleteBookConfirmAction => 'В корзину';

  @override
  String get bookMovedToTrashToast => 'Книга перемещена в корзину';

  @override
  String get settingsTrash => 'Корзина';

  @override
  String get trashEmptyTitle => 'Корзина пуста';

  @override
  String get trashEmptyMessage =>
      'Удалённые книги появятся здесь, и их можно будет восстановить.';

  @override
  String trashDeletedAt(String date) {
    return 'Удалена $date';
  }

  @override
  String get restoreBookAction => 'Восстановить';

  @override
  String get deleteForeverAction => 'Удалить навсегда';

  @override
  String get deleteForeverConfirmTitle => 'Удалить навсегда?';

  @override
  String get deleteForeverConfirmMessage => 'Это действие необратимо';

  @override
  String get bookRestoredToast => 'Книга восстановлена';

  @override
  String get bookDeletedForeverToast => 'Книга удалена навсегда';

  @override
  String pagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count страницы',
      many: '$count страниц',
      few: '$count страницы',
      one: '$count страница',
    );
    return '$_temp0';
  }

  @override
  String percentValue(int percent) {
    return '$percent%';
  }

  @override
  String get readingProgressSemantic => 'Прогресс чтения';

  @override
  String get ratePromptTitle => 'Как вам книга?';

  @override
  String get ratingTitle1 => 'Не моя история';

  @override
  String get ratingSubtitle1 => 'Бывает, и это нормально';

  @override
  String get ratingTitle2 => 'Прошла мимо';

  @override
  String get ratingSubtitle2 => 'Пролистал и пошёл дальше';

  @override
  String get ratingTitle3 => 'Приятное знакомство';

  @override
  String get ratingSubtitle3 => 'Хорошо провёл вечер';

  @override
  String get ratingTitle4 => 'Тепло на душе';

  @override
  String get ratingSubtitle4 => 'Хочется рассказать друзьям';

  @override
  String get ratingTitle5 => 'Книга на всю жизнь';

  @override
  String get ratingSubtitle5 => 'Буду возвращаться';

  @override
  String ratingOptionLabel(int rating, String title) {
    return 'Оценка $rating: $title';
  }

  @override
  String get bestQuotesTitle => 'Лучшие цитаты';

  @override
  String bestQuotesCount(int count, int max) {
    return '$count из $max';
  }

  @override
  String get bestQuotesEmpty =>
      'Сохраните закладку в читалке, и её можно будет вынести сюда';

  @override
  String get quotePickerOpen => 'Выбрать из закладок';

  @override
  String quotePickerCounter(int count, int max) {
    return 'Отмечено $count из $max';
  }

  @override
  String get quotePickerEmpty => 'В этой книге пока нет сохранённых закладок';

  @override
  String get quotePickerEmptyFragments =>
      'Пока нет закладок с фрагментами — выделите текст в читалке';

  @override
  String get quoteLimitToast => 'Можно выбрать не больше трёх цитат';

  @override
  String get removeQuoteTooltip => 'Убрать цитату';

  @override
  String get doneButton => 'Готово';

  @override
  String chapterLabelTitled(int chapter, String title) {
    return 'Глава $chapter · $title';
  }

  @override
  String get bookEmptyMeta => 'В этой книге пока нет страниц';

  @override
  String get pdfNoOutlineState => 'В этом PDF нет оглавления';

  @override
  String get pdfScanNoTextToast =>
      'Это скан без текстового слоя — поиск выполняется через OCR';

  @override
  String get settingsThemesTitle => 'Темы';

  @override
  String get settingsThemesAppSection => 'Тема приложения';

  @override
  String get settingsThemeModeLight => 'Светлый';

  @override
  String get settingsThemeModeDark => 'Тёмный';

  @override
  String get settingsThemesReaderSection => 'Тема чтения';

  @override
  String get settingsThemesIconSection => 'Иконка приложения';

  @override
  String get settingsIconDefault => 'Основная';

  @override
  String get settingsIconPowderAlt => 'Пудровая';

  @override
  String get settingsIconLight => 'Светлая';

  @override
  String get settingsIconDark => 'Тёмная';

  @override
  String get settingsIconSoon => 'Скоро';

  @override
  String get settingsIconNote =>
      'Иконка на домашнем экране обновляется в течение нескольких секунд';

  @override
  String get settingsMoreThemesSoon => 'Скоро больше тем';

  @override
  String get settingsPowderRose => 'Розовая';

  @override
  String get settingsPowderRoseNote => 'Тёплая розовая тема по умолчанию';

  @override
  String get settingsIceTheme => 'Светлая';

  @override
  String get settingsIceThemeNote =>
      'Нейтральная холодная светлая тема с медным акцентом';

  @override
  String get settingsBlueNightTheme => 'Тёмная';

  @override
  String get settingsBlueNightThemeNote =>
      'Нейтральная глубокая тёмная тема с синевой';

  @override
  String get settingsStorageTitle => 'Хранилище и импорт';

  @override
  String get settingsStorageUsed => 'Занято';

  @override
  String get settingsStorageBooks => 'Книги';

  @override
  String get settingsStorageCovers => 'Обложки';

  @override
  String get settingsStorageCache => 'Кэш';

  @override
  String get settingsStorageCalculating => 'Считаем…';

  @override
  String get settingsClearCache => 'Очистить кэш';

  @override
  String get settingsClearCacheConfirmTitle => 'Очистить кэш?';

  @override
  String get settingsClearCacheConfirmBody =>
      'Будут удалены временные файлы конвертации и импорта. Книги, обложки, закладки и прогресс не пострадают.';

  @override
  String get settingsClearCacheConfirmAction => 'Очистить';

  @override
  String settingsCacheClearedToast(Object size) {
    return 'Освобождено $size';
  }

  @override
  String get settingsBackupExport => 'Экспорт резервной копии';

  @override
  String get settingsBackupImport => 'Импорт резервной копии';

  @override
  String get settingsBackupNote =>
      'Копия содержит закладки, цитаты, оценки и прогресс — но не сами файлы книг.';

  @override
  String get settingsBackupExportedToast => 'Резервная копия сохранена';

  @override
  String get settingsBackupExportCancelled => 'Сохранение отменено';

  @override
  String get settingsBackupInvalidFile => 'Это не файл резервной копии Mood';

  @override
  String get settingsBackupNewerVersion =>
      'Копия создана в более новой версии приложения — обновите Mood';

  @override
  String get settingsBackupResultTitle => 'Импорт завершён';

  @override
  String settingsBackupResultBody(Object count, Object skipped) {
    return 'Импортировано закладок: $count\nПропущено книг (не найдены в библиотеке): $skipped';
  }

  @override
  String get settingsBackupImportError => 'Не удалось прочитать файл';

  @override
  String get settingsAboutTitle => 'О приложении';

  @override
  String settingsAboutVersion(Object build, Object version) {
    return 'Версия $version ($build)';
  }

  @override
  String get settingsAboutPolicy => 'Политика конфиденциальности';

  @override
  String get settingsAboutLicenses => 'Лицензии открытого ПО';

  @override
  String get settingsPolicyTitle => 'Политика конфиденциальности';

  @override
  String get settingsThemesEmptyNote =>
      'Оформление применяется сразу и сохраняется';

  @override
  String get closeButton => 'Закрыть';

  @override
  String get importClearResult => 'Очистить выбранный файл';

  @override
  String get confirmButton => 'Подтвердить';

  @override
  String get searchFieldHint => 'Поиск по книге';

  @override
  String get searchMinCharsHint => 'Введите минимум 2 символа';

  @override
  String get searchEmptyState => 'Ничего не найдено';

  @override
  String get searchScanNoTextHint =>
      'Это скан: поиск выполняется через OCR и может занять больше времени';

  @override
  String get searchCappedNote => 'Показаны первые 300 результатов';

  @override
  String get searchBackToResults => 'К результатам';

  @override
  String get searchBackToOrigin => 'Назад к странице';

  @override
  String get settingsThemesSubtitle => 'Оформление приложения и чтения';

  @override
  String get searchClearButton => 'Очистить поиск';
}
