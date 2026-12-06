import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

// NOTE: this policy text is a DRAFT — it needs owner/legal review before
// release. The contact address below is a placeholder TO BE CONFIRMED BY OWNER.
const _policyBody = '''
Политика конфиденциальности приложения Mood

1. Общие положения
Mood — полностью автономное («offline-first») приложение для чтения книг. Оно не требует регистрации и не имеет учётных записей.

2. Сбор данных
Приложение не собирает, не передаёт и не обрабатывает персональные данные. В нём нет аналитики, рекламы, трекеров и любых форм телеметрии. Приложение не обращается к сети при обычном использовании.

3. Хранение данных
Все данные — книги, обложки, закладки, цитаты, оценки и прогресс чтения — хранятся только в песочнице приложения на вашем устройстве. Файлы книг, которые вы добавляете, копируются в приватное хранилище приложения и никуда не передаются.

4. Резервные копии
Экспорт резервной копии (закладки, цитаты, оценки, прогресс — без файлов книг) выполняется только по вашему явному действию. Файл копии сохраняется туда, куда вы укажете, и находится под вашим контролем.

5. Разрешения
Приложение запрашивает доступ только к файлам, которые вы сами выбираете для импорта. Доступ к контактам, геолокации, камере, микрофону и другим данным устройства не используется.

6. Удаление данных
Удаление книги удаляет её файл и связанные данные из хранилища приложения. Полное удаление всех данных происходит при удалении приложения или очистке его данных в настройках системы.

7. Изменения политики
Актуальная версия политики всегда доступна внутри приложения.

8. Контакты
По вопросам конфиденциальности: vlad.k.o.262@yandex.ru
''';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            MoodLayoutTokens.screenPadding,
            MoodLayoutTokens.screenHeaderTopPadding,
            MoodLayoutTokens.screenPadding,
            32,
          ),
          children: [
            MoodPageHeader(
              title: l10n.settingsPolicyTitle,
              wrapTitle: true,
              onBack: context.pop,
            ),
            const SizedBox(height: 18),
            Text(
              _policyBody,
              style: TextStyle(
                fontSize: 14,
                height: 1.55,
                color: tokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
