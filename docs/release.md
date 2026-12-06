# Релиз Mood: подписание, сборка и публикация

Инструкция для владельца репозитория. Всё, что не требует аккаунтов магазинов,
уже подготовлено в репозитории; ниже — шаги, которые остались владельцу.

## 1. Подписание Android (уже настроено)

`android/app/build.gradle.kts` читает `android/key.properties` (файл вне
версионного контроля, в `.gitignore` вместе с `*.jks`). Если файла нет,
debug-сборки работают как обычно, а release-сборка падает с понятным
сообщением — это защита от случайной неподписанной сборки.

Файлы ключа лежат у владельца в `C:\dev\keystore\` (и должны быть скопированы
в `android/` для локальной release-сборки):

```
android/upload-keystore.jks
android/key.properties   # storePassword, keyPassword, keyAlias, storeFile
```

**Сделайте резервную копию обоих файлов** в менеджере паролей или на
зашифрованном носителе: потеря upload-ключа = невозможность обновлять
приложение в Google Play (в RuStore — тоже проблема).

## 2. Настройка секретов для CI (одноразово, ~5 минут)

Release-сборка в CI берёт ключ из GitHub Secrets. Установите их так
(из папки репозитория, нужен установленный `gh` с авторизацией):

```sh
base64 -w0 android/upload-keystore.jks | gh secret set KEYSTORE_BASE64
grep storePassword android/key.properties | cut -d= -f2 | gh secret set KEYSTORE_PASSWORD
grep keyPassword   android/key.properties | cut -d= -f2 | gh secret set KEY_PASSWORD
grep keyAlias      android/key.properties | cut -d= -f2 | gh secret set KEY_ALIAS
```

На Windows (Git Bash) команда `base64` доступна; если `base64 -w0` ругается,
используйте `base64 android/upload-keystore.jks | tr -d '\n' | gh secret set KEYSTORE_BASE64`.

Проверка: `gh secret list` — должны быть четыре секрета.

## 3. Как запустить release-сборку

Джоб `release-android` в `.github/workflows/ci.yml` запускается двумя способами:

1. **Тегом** (рекомендуется для публикации):
   ```sh
   git tag v1.0.0
   git push origin v1.0.0
   ```
2. **Вручную**: GitHub → Actions → CI → Run workflow (workflow_dispatch).

Джоб собирает и **AAB** (`build/app/outputs/bundle/release/app-release.aab` —
для Google Play и RuStore) и **APK** (`build/app/outputs/flutter-apk/app-release.apk`
— для прямой раздачи/тестирования), подписанные upload-ключом, и складывает оба
в артефакт `mood-release-android` (хранится 30 дней).

Если секреты не заданы, джоб падает сразу с понятной ошибкой — до начала сборки.

Перед тегированием не забудьте поднять версию в `pubspec.yaml`
(например `version: 1.0.0+2`, где `+2` — versionCode, должен расти с каждой публикацией).

## 4. Политика конфиденциальности (обязательно для Google Play)

Текст готов: `docs/privacy-policy.md` и `docs/privacy-policy.html`
(синхронизированы с текстом внутри приложения). Что нужно сделать владельцу:

1. **Заменить временный контакт** `vlad.k.o.262@yandex.ru` (личная почта) на отдельный адрес —
   в трёх местах: `docs/privacy-policy.md`, `docs/privacy-policy.html` и
   `lib/presentation/screens/settings/privacy_policy_screen.dart`.
2. **Разместить HTML по публичному URL**. Проще всего — GitHub Pages из этого
   репозитория: Settings → Pages → Source: `main` / папка `docs`. После этого
   политика будет доступна по адресу вида
   `https://<user>.github.io/<repo>/privacy-policy.html`.
3. Этот URL указывается в консолях Google Play, RuStore и App Store.

## 5. Публикация в магазинах (нужны аккаунты владельца)

### Google Play — $25 один раз

1. Регистрация: https://play.google.com/console — оплата $25, подтверждение
   личности (может занять пару дней).
2. Создать приложение, указать пакет `app.mood.reader` (после публикации
   не меняется!).
3. Заполнить карточку по `docs/store-listing.md` (описания, скриншоты,
   иконка 512×512 — отресайзить `assets/brand/icon-1024.png`).
4. Указать URL политики конфиденциальности, пройти анкету контентного
   рейтинга (насилия/контента 18+ нет — будет рейтинг «Для всех»/PEGI 3),
   декларацию данных (Data safety: **данные не собираются и не передаются**).
5. Загрузить AAB в релиз (сначала internal/closed testing, затем production).
   При первой загрузке Google предложит Play App Signing — соглашайтесь
   (Google хранит ключ подписи приложения, ваш upload-key остаётся у вас).

### RuStore — бесплатно (Россия)

1. Регистрация: https://www.rustore.ru/console — нужен аккаунт VK ID;
   для разработчика-юрлица/самозанятого/физлица условия бесплатные.
2. Создать приложение с пакетом `app.mood.reader`, загрузить тот же AAB
   (RuStore принимает и APK).
3. Карточка — по `docs/store-listing.md`, URL политики тот же.

### App Store — $99/год, требуется macOS/Xcode или облачная подпись

**Собрать iOS-релиз без аккаунта Apple Developer невозможно** — нужны
сертификаты и provisioning profile. Поэтому CI-джоб для iOS остаётся
неподписанным (`flutter build ios --debug --no-codesign`). Варианты:

1. Вступить в Apple Developer Program: https://developer.apple.com — $99/год.
2. Подпись и сборка в облаке: Codemagic (https://codemagic.io — есть
   бесплатные минуты, умеет автоматически управлять сертификатами через
   App Store Connect API) или GitHub Actions на `macos-latest` с ручным
   импортом сертификатов из секретов (аналогично KEYSTORE_BASE64).
3. Тестирование через TestFlight, затем публикация в App Store Connect:
   https://appstoreconnect.apple.com.

## 6. Чеклист перед первой публикацией

- [ ] `app.mood.reader` свободен в Google Play / RuStore / App Store (проверить при создании приложений; если занят — менять сейчас, до публикации)
- [ ] Резервная копия `upload-keystore.jks` + `key.properties` сделана
- [ ] 4 секрета CI установлены (`gh secret list`)
- [ ] Контакт в политике заменён на реальный, политика размещена по публичному URL
- [ ] Скриншоты сняты по чеклисту `docs/store-listing.md` (только контент в общественном достоянии!)
- [ ] Тег `v1.0.0` поставлен, артефакты CI собраны и проверены локальной установкой APK
- [ ] Анкеты магазинов заполнены: данные не собираются, контента 18+ нет
