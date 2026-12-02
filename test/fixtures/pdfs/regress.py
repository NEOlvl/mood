"""Regression driver: opens PDF books in Mood on the emulator and screenshots."""
import subprocess, sys, time, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import moodui

ADB = r'C:\Users\User\AppData\Local\Android\Sdk\platform-tools\adb.exe'

def adb(*args):
    return subprocess.run([ADB, *args], capture_output=True, timeout=30).stdout

def relaunch():
    adb('shell', 'am', 'force-stop', 'app.mood.reader')
    adb('shell', 'monkey', '-p', 'app.mood.reader', '-c', 'android.intent.category.LAUNCHER', '1')
    time.sleep(6)

def open_book(title_fragment):
    """From library screen: tap the book, tap read button. Returns success."""
    if not moodui.tap_text(title_fragment, retries=2, wait=1):
        return False
    time.sleep(2.5)
    # read button says either Продолжить or contains 'чтение'
    xml = moodui.dump()
    for label in ('Продолжить', 'Начать'):
        found = moodui.find_bounds(xml, label)
        if found:
            moodui.tap(found[0], found[1])
            return True
    print('read button not found')
    return False

def back_to_library():
    # press back until library search bar visible
    for _ in range(5):
        xml = moodui.dump()
        if moodui.find_bounds(xml, 'Поиск по библиотеке'):
            return True
        adb('shell', 'input', 'keyevent', 'KEYCODE_BACK')
        time.sleep(1.2)
    return False

def logcat_tail(pattern='MoodPdf', lines=15):
    out = subprocess.run([ADB, 'logcat', '-d'], capture_output=True, text=True, errors='replace').stdout
    rows = [l for l in out.splitlines() if pattern in l]
    return rows[-lines:]

if __name__ == '__main__':
    pass
