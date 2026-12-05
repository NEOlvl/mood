# Replicates the JS logic from "Mood — итоговые темы и ТЗ разработчику.html"
# Generates theme-spec.md and prints WCAG validation. Run: python extract_spec.py
import json, re

def B(h, a): return {"h": h, "a": a}

TH = {
"powder-rose": {
 "L": {"n":"Стандартная","canvas":"#F0E4E1","surface":"#F8F0EE","accent":"#D9A9A6","active":"#8F4E55","highlight":"#F0CBA0","textPrimary":"#3A2A2D","textSecondary":"#6E5655","border":B("#3A2A2D",.12),"bookAction":"#7B2741","bookPill":"#E7D6D6","onAction":"#FFFFFF","cover":["#9E5264","#7A2E35","#7B2741","#5B3D6D","#6E4258","#6E1F2D","#435A7A","#2F5D50"]},
 "D": {"n":"Ночная пудра","canvas":"#241A1D","surface":"#31242A","accent":"#5A3C45","active":"#E2A0AC","highlight":"#E3B98A","textPrimary":"#F1E4E0","textSecondary":"#BBA6A6","border":B("#F1E4E0",.12),"bookAction":"#D98A98","bookPill":"#4D383F","onAction":"#2A1519","cover":["#A85A6D","#8A3A42","#8A3050","#69477B","#7C4D66","#7E2838","#4D6890","#37695A"]}},
"neutral": {
 "L": {"n":"Белая Лёд","canvas":"#F5F7F9","surface":"#FFFFFF","accent":"#DDE3E9","active":"#2A3947","highlight":"#A75F37","textPrimary":"#151B21","textSecondary":"#4F5B67","border":B("#151B21",.12),"bookAction":"#2A3947","bookPill":"#DDDFE2","onAction":"#FFFFFF"},
 "D": {"n":"Чёрная Синий мрак","canvas":"#0F1318","surface":"#181D24","accent":"#262D37","active":"#E6ECF2","highlight":"#C8956B","textPrimary":"#EEF2F6","textSecondary":"#9AA6B2","border":B("#FFFFFF",.10),"bookAction":"#DCE5EE","bookPill":"#393E45","onAction":"#10151B"}}}
NC=["#5B4A6B","#3F5A6B","#2F5D50","#7A4B3A","#6B3F4A","#46525F","#5E5A3A","#3A3F6B"]
TH["neutral"]["L"]["cover"]=NC
TH["neutral"]["D"]["cover"]=NC

RD = {
"powder-rose":[["Светлая",{"background":"#F7ECE8","surface":"#FCF6F3","border":"#E6CFCB","primary":"#A24F5E","textPrimary":"#2E2023","textSecondary":"#7A6465","focus":"#A24F5E","onPrimary":"#FFFFFF","accent":"#F0CBA0","onAccent":"#2E2023"}],["Сепия",{"background":"#F3E6D3","surface":"#F9F0E2","border":"#E2D0B6","primary":"#A24F5E","textPrimary":"#3E2C25","textSecondary":"#7A6558","focus":"#A24F5E","onPrimary":"#FFFFFF","accent":"#E8C08F","onAccent":"#3E2C25"}],["Тёмная",{"background":"#241A1D","surface":"#31242A","border":"#4A3A40","primary":"#E2A0AC","textPrimary":"#EBDDD9","textSecondary":"#B5A2A2","focus":"#E2A0AC","onPrimary":"#2A1519","accent":"#E3B98A","onAccent":"#2A1519"}]],
"neutral":[["Светлая",{"background":"#F5F7F9","surface":"#FFFFFF","border":"#DDE3E9","primary":"#2A3947","textPrimary":"#151B21","textSecondary":"#4F5B67","focus":"#2A3947","onPrimary":"#FFFFFF","accent":"#A75F37","onAccent":"#FFFFFF"}],["Сепия",{"background":"#F1E8DA","surface":"#F7F0E4","border":"#DDD1BD","primary":"#2A3947","textPrimary":"#2E2A24","textSecondary":"#6A6256","focus":"#2A3947","onPrimary":"#FFFFFF","accent":"#A75F37","onAccent":"#FFFFFF"}],["Тёмная",{"background":"#0F1318","surface":"#181D24","border":"#2B333D","primary":"#DCE5EE","textPrimary":"#EEF2F6","textSecondary":"#9AA6B2","focus":"#8FB4D9","onPrimary":"#10151B","accent":"#C8956B","onAccent":"#14110F"}]]}

SL=[["powder-rose light","#F0E4E1","#E4C3C0","#8F4E55"],["powder-rose dark","#241A1D","#3A2A30","#E2A0AC"],["neutral light (Лёд)","#F5F7F9","#DDE3E9","#2A3947"],["neutral dark (Синий мрак)","#0F1318","#262D37","#E6ECF2"]]
SP="M512 320Q540 484 704 512Q540 540 512 704Q484 540 320 512Q484 484 512 320Z"
WV="M1024 150C800 170 640 300 560 440C500 540 460 680 300 700C160 716 60 760 0 820V1024H1024Z"
K=["canvas","surface","accent","active","highlight","textPrimary","textSecondary","bookAction","onAction","bookPill"]
PR=[["textPrimary","canvas",4.5],["textPrimary","surface",4.5],["textSecondary","surface",4.5],["textSecondary","canvas",4.5],["textPrimary","accent",4.5],["onAction","bookAction",4.5],["textPrimary","bookPill",4.5],["active","canvas",3],["active","surface",3]]
F="```"

def hx(h): return [int(h[i:i+2],16) for i in (1,3,5)]
def lum(h):
    c=[v/255 for v in hx(h)]
    c=[v/12.92 if v<=.03928 else ((v+.055)/1.055)**2.4 for v in c]
    return .2126*c[0]+.7152*c[1]+.0722*c[2]
def cr(a,b):
    x,y=lum(a),lum(b)
    return (max(x,y)+.05)/(min(x,y)+.05)
def cssJS(b):
    return "rgba(%s,%s)" % (",".join(map(str,hx(b["h"]))), repr(b["a"]))
def dc(h): return "Color(0xFF%s)" % h[1:]
def dcb(b):
    a=round(b["a"]*255)
    return "Color(0x%02X%s)" % (a, b["h"][1:])
def rep(c):
    return [[a+" / "+b, cr(c[a], c[b]), n] for a,b,n in PR]
def covRep(c):
    return [[i+1, cr("#FFFFFF", v)] for i,v in enumerate(c["cover"])]
def IX(t,m):
    return (0 if m=="L" else 1) if t=="powder-rose" else (2 if m=="L" else 3)

def splashSvg(t,m):
    c=TH[t][m]
    L = t=="powder-rose" and m=="L"
    id_=(t.replace("-","")+m)
    sm = "#FFF8F2" if L else c["highlight"]
    def st(x,y,s,f):
        return '<path transform="translate(%s %s) scale(%s)" d="M0-1Q.1-.1 1 0Q.1 .1 0 1Q-.1 .1-1 0Q-.1-.1 0-1Z" fill="%s"/>' % (x,y,s,f)
    moon_fill = "#FFF4EC" if L else c["highlight"]
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 560">'
      '<defs><linearGradient id="g%s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>'
      '<mask id="m%s"><rect width="300" height="560" fill="#fff"/><circle cx="188" cy="440" r="40" fill="#000"/></mask></defs>'
      '<rect width="300" height="560" fill="url(#g%s)"/>'
      '<path d="M0 0H120C128 40 112 70 72 86C40 98 14 120 0 146Z" fill="%s" opacity=".55"/>'
      '<ellipse cx="250" cy="520" rx="120" ry="90" fill="%s" opacity=".35"/>'
      '<ellipse cx="90" cy="570" rx="90" ry="100" fill="%s" opacity=".4"/>'
      '<circle cx="170" cy="430" r="46" fill="%s" mask="url(#m%s)"/>'
      '%s%s%s%s%s%s'
      '<ellipse cx="150" cy="215" rx="108" ry="22" transform="rotate(-8 150 215)" fill="none" stroke="%s" stroke-width="1.2" opacity=".7"/>'
      '<text x="150" y="238" text-anchor="middle" font-family="\'Cormorant Garamond\',Georgia,serif" font-weight="600" font-size="68" fill="%s">Mood</text>'
      '%s'
      '<rect x="90" y="508" width="120" height="3" rx="1.5" fill="%s" opacity=".2"/>'
      '<rect x="90" y="508" width="52" height="3" rx="1.5" fill="%s"/></svg>') % (
        id_, c["canvas"], c["surface"], id_, id_, c["accent"], c["accent"], c["accent"], moon_fill, id_,
        st(40,150,7,c["active"]), st(262,300,6,c["active"]), st(60,420,8,c["active"]),
        st(230,90,4,sm), st(250,380,4,sm), st(70,250,4,sm),
        c["active"], c["active"], st(250,176,7,c["active"]), c["active"], c["active"])

def splashSpec():
    o=["## 6а. Иконка и сплэш по темам\nИконка и in-app сплэш соответствуют теме и режиму. Смена иконки приложения по теме: Android — activity-alias, iOS — setAlternateIconName (система показывает уведомление); включать ли это, решает автор, иначе используется иконка powder-rose light. Нативный сплэш не знает выбранную тему до запуска, он следует системному режиму (светлый #F0E4E1, тёмный #241A1D). In-app сплэш и композиция pre-Android-12 берут цвета активной темы: градиент canvas → surface, формы accent, звёзды и wordmark active, луна и мелкие звёзды highlight (в powder-rose light луна #FFF4EC, мелкие звёзды #FFF8F2).\n\n| Тема и режим | Фон иконки | Волна | Искра | Фон сплэша (canvas → surface) |\n|---|---|---|---|---|"]
    for t,v in TH.items():
        for m,c in v.items():
            s=SL[IX(t,m)]
            o.append("| %s | %s | %s | %s | %s → %s |" % (s[0],s[1],s[2],s[3],c["canvas"],c["surface"]))
    for t,v in TH.items():
        for m in v:
            o.append("\nIn-app сплэш, "+SL[IX(t,m)][0]+" (viewBox 300×560, масштабировать на весь экран, preserveAspectRatio slice):\n"+F+"svg\n"+splashSvg(t,m)+"\n"+F)
    return "\n".join(o)+"\n"

def spec():
    o=[]
    P=o.append
    P("# Mood — спецификация тем (для разработчика)\n")
    P("Приложение Mood (Flutter, app.mood.reader), читалка, офлайн, интерфейс на русском. Задача: добавить в движок тем две темы с двумя режимами каждая. Значения ниже окончательные, придумывать новые цвета и токены не нужно. Все цвета на экранах берутся только из токенов, хардкод запрещён.\n")
    P("## 1. Структура\n- Тема `powder-rose` (по умолчанию): light = «Стандартная», dark = «Ночная пудра». Light — существующий эталон, dark — новый.\n- Тема `neutral`: light = «Белая Лёд», dark = «Чёрная Синий мрак».\n- Допущение: Лёд и Синий мрак оформлены как одна тема с двумя режимами. Если в списке нужны две независимые темы, назначьте ids `ice` (только light) и `blue-night` (только dark) с теми же значениями.\n- Существующие `paper-light` и `graphite-dark` не удалять без решения автора.\n- Схема токенов темы приложения: canvas, surface, accent, active, highlight, textPrimary, textSecondary, border, bookAction, bookPill, onAction, coverPalette (8 цветов).\n")
    J={}
    for t,v in TH.items():
        J[t]={}
        for m,c in v.items():
            q={k:c[k] for k in K}
            q["border"]=cssJS(c["border"])
            q["coverPalette"]=c["cover"]
            J[t]["light" if m=="L" else "dark"]=q
    P("## 2. Токены приложения (JSON)\n"+F+"json\n"+json.dumps(J,indent=1,ensure_ascii=False)+"\n"+F+"\n")
    dart=[]
    for t,v in TH.items():
        for m,c in v.items():
            idt=re.sub(r"-(\w)", lambda x: x.group(1).upper(), t)+("Light" if m=="L" else "Dark")
            lines="\n".join("  %s: %s," % (k, dc(c[k])) for k in K)
            dart.append("const %s = MoodTokens(\n%s\n  border: %s,\n  coverPalette: [%s],\n);" % (idt, lines, dcb(c["border"]), ", ".join(dc(x) for x in c["cover"])))
    P("## 3. Токены на Dart\n"+F+"dart\n"+"\n".join(dart)+"\n"+F+"\n")
    rdjson={t:{n:q for n,q in a} for t,a in RD.items()}
    P("## 4. Темы читалки\nПо три варианта на каждую тему приложения (Светлая, Сепия, Тёмная), одинаковы в обоих режимах приложения. В тёмном режиме по умолчанию открывается «Тёмная». Схема: background, surface, border, primary, textPrimary, textSecondary, focus, onPrimary, accent, onAccent. Сепия для `neutral` и акценты читалки `neutral` предложены дизайнером, утвердить у автора.\n"+F+"json\n"+json.dumps(rdjson,indent=1,ensure_ascii=False)+"\n"+F+"\n")
    P("## 5. Иконка приложения\nМастер 1024×1024 без прозрачности (iOS). Знак — четырёхконечная искра, внутри центрального круга 66% (радиус 338 из 1024). Для читаемости на 48 px деталей мельче нет. Android adaptive: foreground — только искра (path ниже, прозрачный фон), background — плоский цвет слота. Monochrome (Android 13+) — тот же path, один цвет, без фона. Иконка выбирается по теме и режиму (таблица ниже). Существующий розовый арт автора остаётся вариантом для powder-rose light, если автор его подтвердит; SVG-шаблон ниже построен в цветах токенов.\n- Path искры: `"+SP+"`\n- Path волны: `"+WV+"`\n\n| Слот | Фон | Волна | Искра |\n|---|---|---|---|\n"+"\n".join("| %s | %s | %s | %s |" % tuple(s) for s in SL)+"\n\nШаблон мастера:\n"+F+"svg\n<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 1024 1024\"><rect width=\"1024\" height=\"1024\" fill=\"{фон}\"/><path d=\""+WV+"\" fill=\"{волна}\"/><path d=\""+SP+"\" fill=\"{искра}\"/></svg>\n"+F+"\n")
    P("## 6. Сплэш\n- Нативный (Android 12+, iOS): только центральная иконка на плоском фоне. Фон светлого режима системы `#F0E4E1`, тёмного `#241A1D` (Android: values-night). Иконка — искра (foreground-слой). Платформа не знает выбранную тему приложения до запуска, поэтому нативный сплэш следует системному режиму.\n- Внутри приложения: свой launch-экран по существующему mood-splash.html (градиент, дрейфующие круги, луна, звёзды, орбита и wordmark «Mood», прогресс-бар 120×3). Цвета берутся из токенов активной темы: фон — градиент canvas → чуть светлее/темнее, крупные формы — accent с opacity .35–.55, звёзды — active и highlight, wordmark и прогресс — active.\n- pre-Android-12: полноэкранная композиция из mood-splash, фон = canvas активной темы.\n- Шрифт wordmark: Cormorant Garamond 600 (как в файле), положить в ассеты, без сети.\n")
    P(splashSpec())
    P("## 7. Контраст (WCAG AA)\nПроверено формулой WCAG 2.x. Нижняя строка «ниже» означает, что пару нужно скорректировать.\n")
    for t,v in TH.items():
        for m,c in v.items():
            bad=["%s %.2f" % (x[0],x[1]) for x in rep(c) if x[1]<x[2]]
            bc=["cover%d" % x[0] for x in covRep(c) if x[1]<4.5]
            line="- %s %s: " % (t, "light" if m=="L" else "dark")
            if bad or bc:
                line+="ниже порога: "+", ".join(bad+bc)
            else:
                line+="все пары проходят"
            mn=min(x[1] for x in rep(c)[:7])
            line+="; минимум основного текста %.2f:1" % mn
            P(line)
    P("\n## 8. Критерии приёмки\n- Переключение 4 комбинаций (тема × режим) без перезапуска; выбор сохраняется локально.\n- На Главной, Избранном, Закладках, Настройках, Странице книги, Читалке и шите «Вид» нет сырых hex-значений.\n- Фон нигде не #000000; обложки-заглушки берут цвета из coverPalette активной темы.\n- Цели касания ≥ 44 px, шрифты, иконки и графика только из ассетов (нет сетевых ресурсов).\n- Сплэш и иконка приложения соответствуют разделам 5 и 6.\n")
    P("## 9. Открытые вопросы к автору\n- Шрифт wordmark: Lora (бриф) или Cormorant Garamond (текущий сплэш).\n- Белая искра на светлой плашке слабоконтрастна (~1.8:1) на 48 px: для слота default рассмотреть цвет искры #8F4E55.\n- Утвердить сепию и акценты читалки для `neutral`.")
    return "\n".join(o)

out = spec()
import os
os.makedirs(r"C:\dev\mood-project\mood\docs\design", exist_ok=True)
with open(r"C:\dev\mood-project\mood\docs\design\theme-spec.md", "w", encoding="utf-8") as f:
    f.write(out)
print("spec written:", len(out), "chars")

# ---------------- VALIDATION ----------------
print("\n================ VALIDATION ================\n")
for t,v in TH.items():
    for m,c in v.items():
        print("== %s %s (%s) ==" % (t, "light" if m=="L" else "dark", c["n"]))
        for name,ratio,need in rep(c):
            flag = "OK  " if ratio>=need else "FAIL"
            print("  %s %-32s %5.2f:1 (need %.1f)" % (flag, name, ratio, need))
        for i,ratio in covRep(c):
            flag = "OK  " if ratio>=4.5 else "FAIL"
            print("  %s white/cover%-22d %5.2f:1" % (flag, i, ratio))
        for a,b in [("textPrimary","bookAction"),("active","accent"),("highlight","canvas"),("onAction","active")]:
            print("  info %-36s %5.2f:1" % (a+"/"+b, cr(c[a],c[b])))
        print()

print("== READER THEMES ==")
for t,arr in RD.items():
    for n,q in arr:
        pairs=[("textPrimary","background",4.5),("textSecondary","background",4.5),("onPrimary","primary",4.5),("onAccent","accent",4.5),("primary","background",3.0),("focus","background",3.0)]
        print("  %s %s:" % (t, n))
        for a,b,need in pairs:
            r=cr(q[a],q[b])
            print("    %s %s/%s %.2f:1%s" % ("OK  " if r>=need else "FAIL", a, b, r, "" if r>=need else " (need %.1f)"%need))
