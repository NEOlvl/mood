"""Generates the book corpus fixtures for Stage 7 quality testing.

Outputs into test/fixtures/corpus (edge cases) and assets/books (demo books).
Run from the repository root:  python tool/generate_corpus.py
"""

import base64
import os
import random
import zipfile
from datetime import datetime, timezone

WORDS = (
    'степь дорога ветер дом окно свет утро вечер город река сад небо страница '
    'письмо тишина дождь снег трава холм тень голос шаг память взгляд тепло '
    'осень улица переулок крыша садовник звезда карта час дверь книга шорох '
    'берёза камень мост вода птица облако луг тропа дым свеча ключ садовая'
).split()


def varied_paragraph(rng, sentences=6, entropy=False):
    out = []
    for _ in range(sentences):
        words = [rng.choice(WORDS) for _ in range(rng.randint(8, 16))]
        if entropy:
            # Random proper-noun-like and numeric tokens defeat zip compression,
            # simulating the entropy of real prose at scale.
            words.insert(rng.randint(0, len(words) - 1),
                         ''.join(rng.choice('abcdefghijklmnopqrstuvwxyz') for _ in range(9)))
            words.insert(rng.randint(0, len(words) - 1),
                         str(rng.randint(100000, 999999)))
        sentence = ' '.join(words).capitalize() + rng.choice(['.', '.', '…', '.'])
        out.append(sentence)
    return ' '.join(out)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CORPUS = os.path.join(ROOT, 'test', 'fixtures', 'corpus')
DEMO = os.path.join(ROOT, 'assets', 'books')

# 1x1 transparent PNG + a slightly larger valid PNG for image chapters.
PNG_1PX = base64.b64decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='
)

CONTAINER = (
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
    '<rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>'
    '</rootfiles></container>'
)

PARA = (
    'Степь за окном тянулась бесконечно, и каждый холм казался кораблём, '
    'застывшим в травяном море. Анна смотрела на дорогу и думала о письме, '
    'которое так и не решилась отправить. Ветер шевелил страницы блокнота, '
    'и слова, написанные ночью, казались теперь чужими и далёкими. '
)


def chapter_xhtml(title, paragraphs, extra=''):
    paras = ''.join(f'<p>{p}</p>' for p in paragraphs)
    return (
        '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE html>\n'
        '<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="ru" lang="ru">'
        f'<head><meta charset="utf-8"/><title>{title}</title></head>'
        f'<body><h1>{title}</h1>{paras}{extra}</body></html>'
    )


def write_epub(path, title, creator, chapters, nav=None, cover=False,
               images=None, encryption=False, extra_manifest=''):
    """chapters: list of (filename, xhtml). nav: xhtml string or None."""
    opf_items = ''
    spine = ''
    for i, (name, _) in enumerate(chapters):
        opf_items += f'<item id="ch{i}" href="{name}" media-type="application/xhtml+xml"/>'
        spine += f'<itemref idref="ch{i}"/>'
    nav_item = ''
    if nav is not None:
        nav_item = '<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>'
    cover_meta = ''
    cover_item = ''
    if cover:
        cover_meta = '<meta name="cover" content="cover-image"/>'
        cover_item = '<item id="cover-image" href="cover.png" media-type="image/png"/>'
    image_items = ''
    if images:
        for idx, img in enumerate(images):
            image_items += f'<item id="img{idx}" href="image{idx}.png" media-type="image/png"/>'

    opf = (
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="bookid">'
        '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">'
        '<dc:identifier id="bookid">corpus-1</dc:identifier>'
        f'<dc:title>{title}</dc:title>'
        f'<dc:creator>{creator}</dc:creator>'
        '<dc:language>ru</dc:language>'
        '<meta property="dcterms:modified">2024-01-01T00:00:00Z</meta>'
        f'{cover_meta}'
        '</metadata>'
        f'<manifest>{nav_item}{cover_item}{opf_items}{image_items}{extra_manifest}</manifest>'
        f'<spine>{spine}</spine></package>'
    )

    with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED) as z:
        z.writestr('mimetype', 'application/epub+zip', compress_type=zipfile.ZIP_STORED)
        z.writestr('META-INF/container.xml', CONTAINER)
        if encryption:
            z.writestr(
                'META-INF/encryption.xml',
                '<?xml version="1.0" encoding="UTF-8"?>'
                '<encryption xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
                '<EncryptedData><EncryptionMethod Algorithm="http://www.w3.org/2001/04/xmlenc#aes128-cbc"/>'
                '</EncryptedData></encryption>',
            )
        z.writestr('OEBPS/content.opf', opf)
        if nav is not None:
            z.writestr('OEBPS/nav.xhtml', nav)
        if cover:
            z.writestr('OEBPS/cover.png', PNG_1PX)
        if images:
            for idx, img in enumerate(images):
                z.writestr(f'OEBPS/image{idx}.png', img)
        for name, content in chapters:
            z.writestr(f'OEBPS/{name}', content)
    print('written', os.path.relpath(path, ROOT), os.path.getsize(path), 'bytes')


def nav_xhtml(items):
    """items: nested list markup already rendered."""

    return (
        '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE html>\n'
        '<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="ru" lang="ru">'
        '<head><meta charset="utf-8"/><title>Оглавление</title></head><body>'
        '<nav epub:type="toc" xmlns:epub="http://www.idpf.org/2007/ops"><ol>'
        + items + '</ol></nav></body></html>'
    )


def simple_chapters(titles, paras_per_chapter=8):
    out = []
    for i, title in enumerate(titles):
        paras = [PARA + f'Абзац {i + 1}.{j} главы «{title}» продолжает эту историю.'
                 for j in range(1, paras_per_chapter + 1)]
        out.append((f'ch{i}.xhtml', chapter_xhtml(title, paras)))
    return out


def main():
    os.makedirs(CORPUS, exist_ok=True)
    os.makedirs(DEMO, exist_ok=True)

    # --- 1. EPUB without cover ------------------------------------------------
    titles = ['Глава первая. Начало', 'Глава вторая. Дорога', 'Глава третья. Возвращение']
    chapters = simple_chapters(titles)
    nav = nav_xhtml(''.join(
        f'<li><a href="ch{i}.xhtml">{t}</a></li>' for i, t in enumerate(titles)))
    write_epub(os.path.join(CORPUS, 'epub_no_cover.epub'),
               'Степная дорога', 'Автор Проверочный', chapters, nav=nav, cover=False)

    # --- 2. EPUB without TOC --------------------------------------------------
    chapters = simple_chapters(['Утро', 'День'])
    write_epub(os.path.join(CORPUS, 'epub_no_toc.epub'),
               'Книга без оглавления', 'Автор Проверочный', chapters, nav=None)

    # --- 3. EPUB with nested TOC + Cyrillic -----------------------------------
    part_titles = [
        'Часть первая. Тихий город',
        'Глава 1.1. Улица у реки',
        'Глава 1.2. Дом с мезонином',
        'Часть вторая. Дальняя дорога',
        'Глава 2.1. Ёлки у шоссе',
        'Глава 2.2. Прощание в августе',
    ]
    chapters = simple_chapters([part_titles[1], part_titles[2], part_titles[4], part_titles[5]])
    nested = (
        f'<li><span>{part_titles[0]}</span><ol>'
        f'<li><a href="ch0.xhtml">{part_titles[1]}</a></li>'
        f'<li><a href="ch1.xhtml">{part_titles[2]}</a></li>'
        '</ol></li>'
        f'<li><span>{part_titles[3]}</span><ol>'
        f'<li><a href="ch2.xhtml">{part_titles[4]}</a></li>'
        f'<li><a href="ch3.xhtml">{part_titles[5]}</a></li>'
        '</ol></li>'
    )
    write_epub(os.path.join(CORPUS, 'epub_nested_toc.epub'),
               'Вложенное оглавление', 'Автор Проверочный', chapters,
               nav=nav_xhtml(nested), cover=True)

    # --- 4. EPUB with images ---------------------------------------------------
    img_extra = ('<p><img src="image0.png" alt="Иллюстрация первая"/></p>'
                 '<p><img src="image1.png" alt="Иллюстрация вторая"/></p>')
    chapters = []
    for i, title in enumerate(['Первая картинка', 'Вторая картинка']):
        paras = [PARA] * 4
        extra = img_extra if i == 0 else ''
        chapters.append((f'ch{i}.xhtml', chapter_xhtml(title, paras, extra=extra)))
    write_epub(os.path.join(CORPUS, 'epub_with_images.epub'),
               'Книга с иллюстрациями', 'Автор Проверочный', chapters,
               nav=nav_xhtml('<li><a href="ch0.xhtml">Первая картинка</a></li>'),
               images=[PNG_1PX, PNG_1PX])

    # --- 5. Encrypted (DRM marker) EPUB ---------------------------------------
    chapters = simple_chapters(['Закрытая глава'])
    write_epub(os.path.join(CORPUS, 'epub_drm.epub'),
               'Защищённая книга', 'Автор Проверочный', chapters,
               nav=None, encryption=True)

    # --- 6. Corrupted zip ------------------------------------------------------
    good = os.path.join(CORPUS, 'epub_no_cover.epub')
    with open(good, 'rb') as fh:
        data = fh.read()
    with open(os.path.join(CORPUS, 'corrupted.epub'), 'wb') as fh:
        fh.write(data[: len(data) // 3])  # truncated zip
    print('written corrupted.epub (truncated zip)')

    # --- 7. FB2 windows-1251 ---------------------------------------------------
    fb2_cp1251 = (
        '<?xml version="1.0" encoding="windows-1251"?>\n'
        '<FictionBook xmlns:xlink="http://www.w3.org/1999/xlink">'
        '<description><title-info>'
        '<author><first-name>Лев</first-name><last-name>Гарин</last-name></author>'
        '<book-title>Тихая механика</book-title>'
        '</title-info></description>'
        '<body><section><title><p>Первая глава</p></title>'
        '<p>Тёплый вечер стоял над городом, и окна светились ровным светом.</p>'
        '</section><section><title><p>Вторая глава</p></title><p>Утро пришло тихо.</p></section></body>'
        '</FictionBook>'
    )
    with open(os.path.join(CORPUS, 'fb2_windows1251.fb2'), 'wb') as fh:
        fh.write(fb2_cp1251.encode('cp1251'))
    print('written fb2_windows1251.fb2')

    # --- 8. FB2 missing description fields -------------------------------------
    fb2_bare = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<FictionBook><description><title-info></title-info></description>'
        '<body><section><p>Текст без автора и названия, но с живым содержимым.</p></section>'
        '<section><p>Вторая секция.</p></section><section><p>Третья секция.</p></section></body>'
        '</FictionBook>'
    )
    with open(os.path.join(CORPUS, 'fb2_missing_description.fb2'), 'wb') as fh:
        fh.write(fb2_bare.encode('utf-8'))
    print('written fb2_missing_description.fb2')

    # --- 9. Performance corpus: 5MB+ EPUB with 30 chapters ---------------------
    rng = random.Random(20240601)
    big_titles = [f'Глава {i + 1}. Длинная дорога' for i in range(30)]
    big_chapters = []
    for i, title in enumerate(big_titles):
        # ~90 varied paragraphs per chapter -> ~10MB raw Cyrillic text,
        # compresses to ~5MB because words repeat but sentences do not.
        paras = [varied_paragraph(rng, sentences=8, entropy=True) for _ in range(620)]
        big_chapters.append((f'ch{i}.xhtml', chapter_xhtml(title, paras)))
    nav = nav_xhtml(''.join(
        f'<li><a href="ch{i}.xhtml">{t}</a></li>' for i, t in enumerate(big_titles)))
    write_epub(os.path.join(CORPUS, 'perf_big.epub'),
               'Большая книга', 'Производительный Автор', big_chapters, nav=nav)

    # --- 10. Performance corpus: large FB2 -------------------------------------
    fb2_sections = []
    for i in range(40):
        paras = ''.join(
            f'<p>{varied_paragraph(rng, sentences=8)}</p>' for _ in range(60))
        fb2_sections.append(
            f'<section><title><p>Секция {i + 1}</p></title>{paras}</section>')
    fb2_big = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<FictionBook><description><title-info>'
        '<author><first-name>Производительный</first-name><last-name>Автор</last-name></author>'
        '<book-title>Большая книга FB2</book-title>'
        '</title-info></description><body>' + ''.join(fb2_sections) + '</body></FictionBook>'
    )
    with open(os.path.join(CORPUS, 'perf_big.fb2'), 'wb') as fh:
        fh.write(fb2_big.encode('utf-8'))
    print('written perf_big.fb2', os.path.getsize(os.path.join(CORPUS, 'perf_big.fb2')), 'bytes')

    # --- 11-12. Demo EPUBs -----------------------------------------------------
    demo_specs = [
        ('demo_paper_houses.epub', 'Шёпот бумажных домов', 'Мария Лебедева',
         ['Окно в переулок', 'Комната с картами', 'Письма на чердаке', 'Тихий двор']),
        ('demo_northern_garden.epub', 'Северный сад', 'Антон Ветров',
         ['Первый снег', 'Теплица', 'Северное сияние', 'Весенний размороз']),
    ]
    demo_rng = random.Random(77)
    for filename, title, author, chapter_titles in demo_specs:
        demo_chapters = []
        for i, ch_title in enumerate(chapter_titles):
            paras = [varied_paragraph(demo_rng, sentences=7, entropy=True) for _ in range(45)]
            demo_chapters.append((f'ch{i}.xhtml', chapter_xhtml(ch_title, paras)))
        nav = nav_xhtml(''.join(
            f'<li><a href="ch{i}.xhtml">{t}</a></li>' for i, t in enumerate(chapter_titles)))
        write_epub(os.path.join(DEMO, filename), title, author, demo_chapters,
                   nav=nav, cover=False)

    # --- 13. Demo FB2 -----------------------------------------------------------
    demo_fb2_sections = []
    for i, ch_title in enumerate(['Ночное небо', 'Созвездие над крышей', 'Карты звёзд', 'Рассвет']):
        paras = ''.join(
            f'<p>{PARA} Строка {j} главы «{ch_title}».</p>' for j in range(1, 9))
        demo_fb2_sections.append(
            f'<section><title><p>{ch_title}</p></title>{paras}</section>')
    demo_fb2 = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<FictionBook><description><title-info>'
        '<author><first-name>Ольга</first-name><last-name>Мирная</last-name></author>'
        '<book-title>Карты ночного неба</book-title>'
        '</title-info></description><body>' + ''.join(demo_fb2_sections) + '</body></FictionBook>'
    )
    with open(os.path.join(DEMO, 'demo_night_sky.fb2'), 'wb') as fh:
        fh.write(demo_fb2.encode('utf-8'))
    print('written demo_night_sky.fb2', os.path.getsize(os.path.join(DEMO, 'demo_night_sky.fb2')))

    # --- 14. Demo PDF ------------------------------------------------------------
    write_water_lines_pdf(os.path.join(DEMO, 'demo_water_lines.pdf'))


def write_water_lines_pdf(path):
    """Writes the two-page Cyrillic demo PDF with an embedded Lora subset.

    fpdf2 is already available in the development Python environment. It handles
    the font subsetting, ToUnicode map, compressed streams, and byte-accurate xref
    table required for both searchable text extraction and pdfium rendering.
    """
    try:
        from fpdf import FPDF
    except ImportError as exc:
        raise RuntimeError(
            'fpdf2 is required to generate the searchable Cyrillic demo PDF'
        ) from exc

    font_path = os.path.join(ROOT, 'assets', 'fonts', 'Lora-Variable.ttf')
    if not os.path.exists(font_path):
        raise FileNotFoundError(font_path)

    title = 'Линии воды'
    author = 'Павел Реутов'
    pages = [
        [
            'Над чёрной рекою туман не спешит.\n'
            'Рассвет серебрит на воде\n'
            'тончайшие линии — знаки пути,\n'
            'заметные только в тишине.',

            'И кажется: если подольше смотреть,\n'
            'волна отступит от глаз,\n'
            'останется свет, и в нём — наизусть\n'
            'вся наша короткая жизнь.',

            'Плывут между ив желтоватые листья,\n'
            'и каждый лист — как слово,\n'
            'что река доносит без шума\n'
            'до самого города снова.',
        ],
        [
            'У берега лодка качается плавно,\n'
            'и вёсла не тревожат покой.\n'
            'Вода повторяет движенье облаков,\n'
            'храня их движенье под собой.',

            'А вечером город зажжёт фонари,\n'
            'и река раздвоит их жёлтый огонь.\n'
            'Меж линий воды, как меж строчек судьбы,\n'
            'мы видим дорогу вперёд.',

            'Тогда на последнем холодном разводе\n'
            'мы больше не спросим, зачем\n'
            'идут за течением линии воды\n'
            'и свет уносится за ним.',
        ],
    ]

    pdf = FPDF(format='A4', unit='mm')
    pdf.set_margins(28, 24, 28)
    pdf.set_auto_page_break(False)
    pdf.set_creation_date(datetime(2024, 1, 1, tzinfo=timezone.utc))
    pdf.set_creator('Mood corpus generator')
    pdf.set_title(title)
    pdf.set_author(author)
    pdf.set_lang('ru')
    pdf.add_font('Lora', '', font_path)

    for page_index, stanzas in enumerate(pages):
        pdf.add_page()
        if page_index == 0:
            pdf.set_y(36)
            pdf.set_font('Lora', '', 25)
            pdf.multi_cell(0, 12, title, align='C')
            pdf.ln(3)
            pdf.set_font('Lora', '', 13)
            pdf.multi_cell(0, 8, author, align='C')
            pdf.ln(13)
        else:
            pdf.set_y(36)

        pdf.set_font('Lora', '', 15)
        for stanza in stanzas:
            pdf.multi_cell(0, 8.5, stanza, align='L')
            pdf.ln(7)

        pdf.set_y(-19)
        pdf.set_font('Lora', '', 10)
        pdf.cell(0, 6, str(page_index + 1), align='C')

    pdf.output(path)
    print('written', os.path.basename(path), os.path.getsize(path), 'bytes')


if __name__ == '__main__':
    main()
