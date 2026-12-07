# -*- coding: utf-8 -*-
"""Скриншоты ключевых экранов mood.html после перекраски."""
import pathlib
from playwright.sync_api import sync_playwright

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE / 'shots' / 'new'
OUT.mkdir(parents=True, exist_ok=True)
URL = (HERE / 'mood.html').as_uri()

with sync_playwright() as p:
    browser = p.chromium.launch()
    page = browser.new_page(viewport={'width': 460, 'height': 950})
    page.goto(URL)
    page.wait_for_timeout(1200)

    def shot(name):
        page.screenshot(path=str(OUT / name))
        print('shot:', name)

    # 1. главная
    shot('01_home.png')

    # 2. страница книги (тап по обложке в сетке)
    page.click('#book-grid .cov')
    page.wait_for_timeout(500)
    shot('02_book.png')

    # 3. читалка (кнопка «Продолжить чтение»)
    page.click('.bk-info .m-btn')
    page.wait_for_timeout(600)
    shot('03_reader_light.png')

    # 4. шит оформления
    page.click('[data-action="open-sheet"]')
    page.wait_for_timeout(600)
    shot('04_sheet.png')

    # 5. сепия
    page.click('.sh-theme[data-t="sepia"]')
    page.wait_for_timeout(400)
    page.click('.sheet-dim')
    page.wait_for_timeout(500)
    shot('05_reader_sepia.png')

    # 6. тёмная
    page.click('[data-action="open-sheet"]')
    page.wait_for_timeout(500)
    page.click('.sh-theme[data-t="dark"]')
    page.wait_for_timeout(400)
    page.click('.sheet-dim')
    page.wait_for_timeout(500)
    shot('06_reader_dark.png')

    # 7. возврат к светлой, закладки
    page.click('[data-action="open-sheet"]')
    page.wait_for_timeout(500)
    page.click('.sh-theme[data-t="light"]')
    page.wait_for_timeout(300)
    page.click('.sheet-dim')
    page.wait_for_timeout(400)
    # быстрая закладка -> редактор
    page.click('[data-action="quick-bookmark"]')
    page.wait_for_timeout(600)
    shot('07_bookmark_editor.png')
    page.click('[data-action="save-bookmark"]')
    page.wait_for_timeout(500)

    # 8. экран закладок
    page.click('[data-action="back-book"]')
    page.wait_for_timeout(400)
    page.click('#screen-book [data-action="go-home"]')
    page.wait_for_timeout(400)
    page.click('.screen.active [data-nav="screen-bookmarks"]')
    page.wait_for_timeout(500)
    shot('08_bookmarks.png')

    # 9. добавить книгу
    page.click('.screen.active [data-nav="screen-home"]')
    page.wait_for_timeout(400)
    page.click('[data-action="go-add"]')
    page.wait_for_timeout(500)
    shot('09_add.png')

    # 10. настройки
    page.click('#screen-add [data-action="go-home"]')
    page.wait_for_timeout(300)
    page.click('.screen.active [data-nav="screen-settings"]')
    page.wait_for_timeout(500)
    shot('10_settings.png')

    browser.close()
print('done')
