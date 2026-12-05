# Mood — спецификация тем (для разработчика)

Приложение Mood (Flutter, app.mood.reader), читалка, офлайн, интерфейс на русском. Задача: добавить в движок тем две темы с двумя режимами каждая. Значения ниже окончательные, придумывать новые цвета и токены не нужно. Все цвета на экранах берутся только из токенов, хардкод запрещён.

## 1. Структура
- Тема `powder-rose` (по умолчанию): light = «Стандартная», dark = «Ночная пудра». Light — существующий эталон, dark — новый.
- Тема `neutral`: light = «Белая Лёд», dark = «Чёрная Синий мрак».
- Допущение: Лёд и Синий мрак оформлены как одна тема с двумя режимами. Если в списке нужны две независимые темы, назначьте ids `ice` (только light) и `blue-night` (только dark) с теми же значениями.
- Существующие `paper-light` и `graphite-dark` не удалять без решения автора.
- Схема токенов темы приложения: canvas, surface, accent, active, highlight, textPrimary, textSecondary, border, bookAction, bookPill, onAction, coverPalette (8 цветов).

## 2. Токены приложения (JSON)
```json
{
 "powder-rose": {
  "light": {
   "canvas": "#F0E4E1",
   "surface": "#F8F0EE",
   "accent": "#D9A9A6",
   "active": "#8F4E55",
   "highlight": "#F0CBA0",
   "textPrimary": "#3A2A2D",
   "textSecondary": "#6E5655",
   "bookAction": "#7B2741",
   "onAction": "#FFFFFF",
   "bookPill": "#E7D6D6",
   "border": "rgba(58,42,45,0.12)",
   "coverPalette": [
    "#9E5264",
    "#7A2E35",
    "#7B2741",
    "#5B3D6D",
    "#6E4258",
    "#6E1F2D",
    "#435A7A",
    "#2F5D50"
   ]
  },
  "dark": {
   "canvas": "#241A1D",
   "surface": "#31242A",
   "accent": "#5A3C45",
   "active": "#E2A0AC",
   "highlight": "#E3B98A",
   "textPrimary": "#F1E4E0",
   "textSecondary": "#BBA6A6",
   "bookAction": "#D98A98",
   "onAction": "#2A1519",
   "bookPill": "#4D383F",
   "border": "rgba(241,228,224,0.12)",
   "coverPalette": [
    "#A85A6D",
    "#8A3A42",
    "#8A3050",
    "#69477B",
    "#7C4D66",
    "#7E2838",
    "#4D6890",
    "#37695A"
   ]
  }
 },
 "neutral": {
  "light": {
   "canvas": "#F5F7F9",
   "surface": "#FFFFFF",
   "accent": "#DDE3E9",
   "active": "#2A3947",
   "highlight": "#A75F37",
   "textPrimary": "#151B21",
   "textSecondary": "#4F5B67",
   "bookAction": "#2A3947",
   "onAction": "#FFFFFF",
   "bookPill": "#DDDFE2",
   "border": "rgba(21,27,33,0.12)",
   "coverPalette": [
    "#5B4A6B",
    "#3F5A6B",
    "#2F5D50",
    "#7A4B3A",
    "#6B3F4A",
    "#46525F",
    "#5E5A3A",
    "#3A3F6B"
   ]
  },
  "dark": {
   "canvas": "#0F1318",
   "surface": "#181D24",
   "accent": "#262D37",
   "active": "#E6ECF2",
   "highlight": "#C8956B",
   "textPrimary": "#EEF2F6",
   "textSecondary": "#9AA6B2",
   "bookAction": "#DCE5EE",
   "onAction": "#10151B",
   "bookPill": "#393E45",
   "border": "rgba(255,255,255,0.1)",
   "coverPalette": [
    "#5B4A6B",
    "#3F5A6B",
    "#2F5D50",
    "#7A4B3A",
    "#6B3F4A",
    "#46525F",
    "#5E5A3A",
    "#3A3F6B"
   ]
  }
 }
}
```

## 3. Токены на Dart
```dart
const powderRoseLight = MoodTokens(
  canvas: Color(0xFFF0E4E1),
  surface: Color(0xFFF8F0EE),
  accent: Color(0xFFD9A9A6),
  active: Color(0xFF8F4E55),
  highlight: Color(0xFFF0CBA0),
  textPrimary: Color(0xFF3A2A2D),
  textSecondary: Color(0xFF6E5655),
  bookAction: Color(0xFF7B2741),
  onAction: Color(0xFFFFFFFF),
  bookPill: Color(0xFFE7D6D6),
  border: Color(0x1F3A2A2D),
  coverPalette: [Color(0xFF9E5264), Color(0xFF7A2E35), Color(0xFF7B2741), Color(0xFF5B3D6D), Color(0xFF6E4258), Color(0xFF6E1F2D), Color(0xFF435A7A), Color(0xFF2F5D50)],
);
const powderRoseDark = MoodTokens(
  canvas: Color(0xFF241A1D),
  surface: Color(0xFF31242A),
  accent: Color(0xFF5A3C45),
  active: Color(0xFFE2A0AC),
  highlight: Color(0xFFE3B98A),
  textPrimary: Color(0xFFF1E4E0),
  textSecondary: Color(0xFFBBA6A6),
  bookAction: Color(0xFFD98A98),
  onAction: Color(0xFF2A1519),
  bookPill: Color(0xFF4D383F),
  border: Color(0x1FF1E4E0),
  coverPalette: [Color(0xFFA85A6D), Color(0xFF8A3A42), Color(0xFF8A3050), Color(0xFF69477B), Color(0xFF7C4D66), Color(0xFF7E2838), Color(0xFF4D6890), Color(0xFF37695A)],
);
const neutralLight = MoodTokens(
  canvas: Color(0xFFF5F7F9),
  surface: Color(0xFFFFFFFF),
  accent: Color(0xFFDDE3E9),
  active: Color(0xFF2A3947),
  highlight: Color(0xFFA75F37),
  textPrimary: Color(0xFF151B21),
  textSecondary: Color(0xFF4F5B67),
  bookAction: Color(0xFF2A3947),
  onAction: Color(0xFFFFFFFF),
  bookPill: Color(0xFFDDDFE2),
  border: Color(0x1F151B21),
  coverPalette: [Color(0xFF5B4A6B), Color(0xFF3F5A6B), Color(0xFF2F5D50), Color(0xFF7A4B3A), Color(0xFF6B3F4A), Color(0xFF46525F), Color(0xFF5E5A3A), Color(0xFF3A3F6B)],
);
const neutralDark = MoodTokens(
  canvas: Color(0xFF0F1318),
  surface: Color(0xFF181D24),
  accent: Color(0xFF262D37),
  active: Color(0xFFE6ECF2),
  highlight: Color(0xFFC8956B),
  textPrimary: Color(0xFFEEF2F6),
  textSecondary: Color(0xFF9AA6B2),
  bookAction: Color(0xFFDCE5EE),
  onAction: Color(0xFF10151B),
  bookPill: Color(0xFF393E45),
  border: Color(0x1AFFFFFF),
  coverPalette: [Color(0xFF5B4A6B), Color(0xFF3F5A6B), Color(0xFF2F5D50), Color(0xFF7A4B3A), Color(0xFF6B3F4A), Color(0xFF46525F), Color(0xFF5E5A3A), Color(0xFF3A3F6B)],
);
```

## 4. Темы читалки
По три варианта на каждую тему приложения (Светлая, Сепия, Тёмная), одинаковы в обоих режимах приложения. В тёмном режиме по умолчанию открывается «Тёмная». Схема: background, surface, border, primary, textPrimary, textSecondary, focus, onPrimary, accent, onAccent. Сепия для `neutral` и акценты читалки `neutral` предложены дизайнером, утвердить у автора.
```json
{
 "powder-rose": {
  "Светлая": {
   "background": "#F7ECE8",
   "surface": "#FCF6F3",
   "border": "#E6CFCB",
   "primary": "#A24F5E",
   "textPrimary": "#2E2023",
   "textSecondary": "#7A6465",
   "focus": "#A24F5E",
   "onPrimary": "#FFFFFF",
   "accent": "#F0CBA0",
   "onAccent": "#2E2023"
  },
  "Сепия": {
   "background": "#F3E6D3",
   "surface": "#F9F0E2",
   "border": "#E2D0B6",
   "primary": "#A24F5E",
   "textPrimary": "#3E2C25",
   "textSecondary": "#7A6558",
   "focus": "#A24F5E",
   "onPrimary": "#FFFFFF",
   "accent": "#E8C08F",
   "onAccent": "#3E2C25"
  },
  "Тёмная": {
   "background": "#241A1D",
   "surface": "#31242A",
   "border": "#4A3A40",
   "primary": "#E2A0AC",
   "textPrimary": "#EBDDD9",
   "textSecondary": "#B5A2A2",
   "focus": "#E2A0AC",
   "onPrimary": "#2A1519",
   "accent": "#E3B98A",
   "onAccent": "#2A1519"
  }
 },
 "neutral": {
  "Светлая": {
   "background": "#F5F7F9",
   "surface": "#FFFFFF",
   "border": "#DDE3E9",
   "primary": "#2A3947",
   "textPrimary": "#151B21",
   "textSecondary": "#4F5B67",
   "focus": "#2A3947",
   "onPrimary": "#FFFFFF",
   "accent": "#A75F37",
   "onAccent": "#FFFFFF"
  },
  "Сепия": {
   "background": "#F1E8DA",
   "surface": "#F7F0E4",
   "border": "#DDD1BD",
   "primary": "#2A3947",
   "textPrimary": "#2E2A24",
   "textSecondary": "#6A6256",
   "focus": "#2A3947",
   "onPrimary": "#FFFFFF",
   "accent": "#A75F37",
   "onAccent": "#FFFFFF"
  },
  "Тёмная": {
   "background": "#0F1318",
   "surface": "#181D24",
   "border": "#2B333D",
   "primary": "#DCE5EE",
   "textPrimary": "#EEF2F6",
   "textSecondary": "#9AA6B2",
   "focus": "#8FB4D9",
   "onPrimary": "#10151B",
   "accent": "#C8956B",
   "onAccent": "#14110F"
  }
 }
}
```

## 5. Иконка приложения
Мастер 1024×1024 без прозрачности (iOS). Знак — четырёхконечная искра, внутри центрального круга 66% (радиус 338 из 1024). Для читаемости на 48 px деталей мельче нет. Android adaptive: foreground — только искра (path ниже, прозрачный фон), background — плоский цвет слота. Monochrome (Android 13+) — тот же path, один цвет, без фона. Иконка выбирается по теме и режиму (таблица ниже). Существующий розовый арт автора остаётся вариантом для powder-rose light, если автор его подтвердит; SVG-шаблон ниже построен в цветах токенов.
- Path искры: `M512 320Q540 484 704 512Q540 540 512 704Q484 540 320 512Q484 484 512 320Z`
- Path волны: `M1024 150C800 170 640 300 560 440C500 540 460 680 300 700C160 716 60 760 0 820V1024H1024Z`

| Слот | Фон | Волна | Искра |
|---|---|---|---|
| powder-rose light | #F0E4E1 | #E4C3C0 | #8F4E55 |
| powder-rose dark | #241A1D | #3A2A30 | #E2A0AC |
| neutral light (Лёд) | #F5F7F9 | #DDE3E9 | #2A3947 |
| neutral dark (Синий мрак) | #0F1318 | #262D37 | #E6ECF2 |

Шаблон мастера:
```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024"><rect width="1024" height="1024" fill="{фон}"/><path d="M1024 150C800 170 640 300 560 440C500 540 460 680 300 700C160 716 60 760 0 820V1024H1024Z" fill="{волна}"/><path d="M512 320Q540 484 704 512Q540 540 512 704Q484 540 320 512Q484 484 512 320Z" fill="{искра}"/></svg>
```

## 6. Сплэш
- Нативный (Android 12+, iOS): только центральная иконка на плоском фоне. Фон светлого режима системы `#F0E4E1`, тёмного `#241A1D` (Android: values-night). Иконка — искра (foreground-слой). Платформа не знает выбранную тему приложения до запуска, поэтому нативный сплэш следует системному режиму.
- Внутри приложения: свой launch-экран по существующему mood-splash.html (градиент, дрейфующие круги, луна, звёзды, орбита и wordmark «Mood», прогресс-бар 120×3). Цвета берутся из токенов активной темы: фон — градиент canvas → чуть светлее/темнее, крупные формы — accent с opacity .35–.55, звёзды — active и highlight, wordmark и прогресс — active.
- pre-Android-12: полноэкранная композиция из mood-splash, фон = canvas активной темы.
- Шрифт wordmark: Cormorant Garamond 600 (как в файле), положить в ассеты, без сети.

## 6а. Иконка и сплэш по темам
Иконка и in-app сплэш соответствуют теме и режиму. Смена иконки приложения по теме: Android — activity-alias, iOS — setAlternateIconName (система показывает уведомление); включать ли это, решает автор, иначе используется иконка powder-rose light. Нативный сплэш не знает выбранную тему до запуска, он следует системному режиму (светлый #F0E4E1, тёмный #241A1D). In-app сплэш и композиция pre-Android-12 берут цвета активной темы: градиент canvas → surface, формы accent, звёзды и wordmark active, луна и мелкие звёзды highlight (в powder-rose light луна #FFF4EC, мелкие звёзды #FFF8F2).

| Тема и режим | Фон иконки | Волна | Искра | Фон сплэша (canvas → surface) |
|---|---|---|---|---|
| powder-rose light | #F0E4E1 | #E4C3C0 | #8F4E55 | #F0E4E1 → #F8F0EE |
| powder-rose dark | #241A1D | #3A2A30 | #E2A0AC | #241A1D → #31242A |
| neutral light (Лёд) | #F5F7F9 | #DDE3E9 | #2A3947 | #F5F7F9 → #FFFFFF |
| neutral dark (Синий мрак) | #0F1318 | #262D37 | #E6ECF2 | #0F1318 → #181D24 |

In-app сплэш, powder-rose light (viewBox 300×560, масштабировать на весь экран, preserveAspectRatio slice):
```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 560"><defs><linearGradient id="gpowderroseL" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F0E4E1"/><stop offset="1" stop-color="#F8F0EE"/></linearGradient><mask id="mpowderroseL"><rect width="300" height="560" fill="#fff"/><circle cx="188" cy="440" r="40" fill="#000"/></mask></defs><rect width="300" height="560" fill="url(#gpowderroseL)"/><path d="M0 0H120C128 40 112 70 72 86C40 98 14 120 0 146Z" fill="#D9A9A6" opacity=".55"/><ellipse cx="250" cy="520" rx="120" ry="90" fill="#D9A9A6" opacity=".35"/><ellipse cx="90" cy="570" rx="90" ry="100" fill="#D9A9A6" opacity=".4"/><circle cx="170" cy="430" r="46" fill="#FFF4EC" mask="url(#mpowderroseL)"/><path transform="translate(40 150) scale(7)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#8F4E55"/><path transform="translate(262 300) scale(6)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#8F4E55"/><path transform="translate(60 420) scale(8)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#8F4E55"/><path transform="translate(230 90) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#FFF8F2"/><path transform="translate(250 380) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#FFF8F2"/><path transform="translate(70 250) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#FFF8F2"/><ellipse cx="150" cy="215" rx="108" ry="22" transform="rotate(-8 150 215)" fill="none" stroke="#8F4E55" stroke-width="1.2" opacity=".7"/><text x="150" y="238" text-anchor="middle" font-family="'Cormorant Garamond',Georgia,serif" font-weight="600" font-size="68" fill="#8F4E55">Mood</text><path transform="translate(250 176) scale(7)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#8F4E55"/><rect x="90" y="508" width="120" height="3" rx="1.5" fill="#8F4E55" opacity=".2"/><rect x="90" y="508" width="52" height="3" rx="1.5" fill="#8F4E55"/></svg>
```

In-app сплэш, powder-rose dark (viewBox 300×560, масштабировать на весь экран, preserveAspectRatio slice):
```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 560"><defs><linearGradient id="gpowderroseD" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#241A1D"/><stop offset="1" stop-color="#31242A"/></linearGradient><mask id="mpowderroseD"><rect width="300" height="560" fill="#fff"/><circle cx="188" cy="440" r="40" fill="#000"/></mask></defs><rect width="300" height="560" fill="url(#gpowderroseD)"/><path d="M0 0H120C128 40 112 70 72 86C40 98 14 120 0 146Z" fill="#5A3C45" opacity=".55"/><ellipse cx="250" cy="520" rx="120" ry="90" fill="#5A3C45" opacity=".35"/><ellipse cx="90" cy="570" rx="90" ry="100" fill="#5A3C45" opacity=".4"/><circle cx="170" cy="430" r="46" fill="#E3B98A" mask="url(#mpowderroseD)"/><path transform="translate(40 150) scale(7)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E2A0AC"/><path transform="translate(262 300) scale(6)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E2A0AC"/><path transform="translate(60 420) scale(8)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E2A0AC"/><path transform="translate(230 90) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E3B98A"/><path transform="translate(250 380) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E3B98A"/><path transform="translate(70 250) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E3B98A"/><ellipse cx="150" cy="215" rx="108" ry="22" transform="rotate(-8 150 215)" fill="none" stroke="#E2A0AC" stroke-width="1.2" opacity=".7"/><text x="150" y="238" text-anchor="middle" font-family="'Cormorant Garamond',Georgia,serif" font-weight="600" font-size="68" fill="#E2A0AC">Mood</text><path transform="translate(250 176) scale(7)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E2A0AC"/><rect x="90" y="508" width="120" height="3" rx="1.5" fill="#E2A0AC" opacity=".2"/><rect x="90" y="508" width="52" height="3" rx="1.5" fill="#E2A0AC"/></svg>
```

In-app сплэш, neutral light (Лёд) (viewBox 300×560, масштабировать на весь экран, preserveAspectRatio slice):
```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 560"><defs><linearGradient id="gneutralL" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F5F7F9"/><stop offset="1" stop-color="#FFFFFF"/></linearGradient><mask id="mneutralL"><rect width="300" height="560" fill="#fff"/><circle cx="188" cy="440" r="40" fill="#000"/></mask></defs><rect width="300" height="560" fill="url(#gneutralL)"/><path d="M0 0H120C128 40 112 70 72 86C40 98 14 120 0 146Z" fill="#DDE3E9" opacity=".55"/><ellipse cx="250" cy="520" rx="120" ry="90" fill="#DDE3E9" opacity=".35"/><ellipse cx="90" cy="570" rx="90" ry="100" fill="#DDE3E9" opacity=".4"/><circle cx="170" cy="430" r="46" fill="#A75F37" mask="url(#mneutralL)"/><path transform="translate(40 150) scale(7)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#2A3947"/><path transform="translate(262 300) scale(6)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#2A3947"/><path transform="translate(60 420) scale(8)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#2A3947"/><path transform="translate(230 90) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#A75F37"/><path transform="translate(250 380) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#A75F37"/><path transform="translate(70 250) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#A75F37"/><ellipse cx="150" cy="215" rx="108" ry="22" transform="rotate(-8 150 215)" fill="none" stroke="#2A3947" stroke-width="1.2" opacity=".7"/><text x="150" y="238" text-anchor="middle" font-family="'Cormorant Garamond',Georgia,serif" font-weight="600" font-size="68" fill="#2A3947">Mood</text><path transform="translate(250 176) scale(7)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#2A3947"/><rect x="90" y="508" width="120" height="3" rx="1.5" fill="#2A3947" opacity=".2"/><rect x="90" y="508" width="52" height="3" rx="1.5" fill="#2A3947"/></svg>
```

In-app сплэш, neutral dark (Синий мрак) (viewBox 300×560, масштабировать на весь экран, preserveAspectRatio slice):
```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 560"><defs><linearGradient id="gneutralD" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0F1318"/><stop offset="1" stop-color="#181D24"/></linearGradient><mask id="mneutralD"><rect width="300" height="560" fill="#fff"/><circle cx="188" cy="440" r="40" fill="#000"/></mask></defs><rect width="300" height="560" fill="url(#gneutralD)"/><path d="M0 0H120C128 40 112 70 72 86C40 98 14 120 0 146Z" fill="#262D37" opacity=".55"/><ellipse cx="250" cy="520" rx="120" ry="90" fill="#262D37" opacity=".35"/><ellipse cx="90" cy="570" rx="90" ry="100" fill="#262D37" opacity=".4"/><circle cx="170" cy="430" r="46" fill="#C8956B" mask="url(#mneutralD)"/><path transform="translate(40 150) scale(7)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E6ECF2"/><path transform="translate(262 300) scale(6)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E6ECF2"/><path transform="translate(60 420) scale(8)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E6ECF2"/><path transform="translate(230 90) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#C8956B"/><path transform="translate(250 380) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#C8956B"/><path transform="translate(70 250) scale(4)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#C8956B"/><ellipse cx="150" cy="215" rx="108" ry="22" transform="rotate(-8 150 215)" fill="none" stroke="#E6ECF2" stroke-width="1.2" opacity=".7"/><text x="150" y="238" text-anchor="middle" font-family="'Cormorant Garamond',Georgia,serif" font-weight="600" font-size="68" fill="#E6ECF2">Mood</text><path transform="translate(250 176) scale(7)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="#E6ECF2"/><rect x="90" y="508" width="120" height="3" rx="1.5" fill="#E6ECF2" opacity=".2"/><rect x="90" y="508" width="52" height="3" rx="1.5" fill="#E6ECF2"/></svg>
```

## 7. Контраст (WCAG AA)
Проверено формулой WCAG 2.x. Нижняя строка «ниже» означает, что пару нужно скорректировать.

- powder-rose light: все пары проходят; минимум основного текста 5.40:1
- powder-rose dark: все пары проходят; минимум основного текста 6.44:1
- neutral light: все пары проходят; минимум основного текста 6.46:1
- neutral dark: все пары проходят; минимум основного текста 6.83:1

## 8. Критерии приёмки
- Переключение 4 комбинаций (тема × режим) без перезапуска; выбор сохраняется локально.
- На Главной, Избранном, Закладках, Настройках, Странице книги, Читалке и шите «Вид» нет сырых hex-значений.
- Фон нигде не #000000; обложки-заглушки берут цвета из coverPalette активной темы.
- Цели касания ≥ 44 px, шрифты, иконки и графика только из ассетов (нет сетевых ресурсов).
- Сплэш и иконка приложения соответствуют разделам 5 и 6.

## 9. Открытые вопросы к автору
- Шрифт wordmark: Lora (бриф) или Cormorant Garamond (текущий сплэш).
- Белая искра на светлой плашке слабоконтрастна (~1.8:1) на 48 px: для слота default рассмотреть цвет искры #8F4E55.
- Утвердить сепию и акценты читалки для `neutral`.