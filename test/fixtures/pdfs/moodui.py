"""UI automation helper for Mood on emulator: dump UI, find text, tap it."""
import subprocess, sys, re, time, os

ADB = r'C:\Users\User\AppData\Local\Android\Sdk\platform-tools\adb.exe'
TEMP = os.environ.get('TEMP', r'C:\Users\User\AppData\Local\Temp')

def adb(*args, timeout=30):
    return subprocess.run([ADB, *args], capture_output=True, text=False, timeout=timeout).stdout

def dump():
    adb('shell', 'uiautomator', 'dump', '/sdcard/ui.xml')
    data = adb('shell', 'cat', '/sdcard/ui.xml')
    return data.decode('utf-8', 'replace')

def find_bounds(xml, text):
    # collect all nodes containing the text; prefer exact matches and the
    # smallest bounding box (merged semantics blocks cover the whole screen)
    candidates = []
    pat = r'<node[^>]*(?:text|content-desc)="([^"]*)"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"'
    for m in re.finditer(pat, xml):
        label = m.group(1)
        if text.lower() in label.lower():
            x1, y1, x2, y2 = (int(m.group(i)) for i in range(2, 6))
            area = (x2 - x1) * (y2 - y1)
            exact = 0 if label.strip().lower() == text.lower() else 1
            candidates.append((exact, area, (x1 + x2) // 2, (y1 + y2) // 2, label))
    if candidates:
        candidates.sort()
        best = candidates[0]
        return (best[2], best[3], best[4])
    return None

def tap(x, y):
    adb('shell', 'input', 'tap', str(x), str(y))

def shot(name):
    data = subprocess.run([ADB, 'exec-out', 'screencap', '-p'], capture_output=True).stdout
    path = os.path.join(TEMP, name)
    with open(path, 'wb') as f:
        f.write(data)
    print('shot:', path, len(data), 'bytes')

def tap_text(text, retries=3, wait=1.5):
    for attempt in range(retries):
        xml = dump()
        found = find_bounds(xml, text)
        if found:
            print(f'tap "{found[2]}" at {found[0]},{found[1]}')
            tap(found[0], found[1])
            return True
        time.sleep(wait)
    print(f'NOT FOUND: {text}')
    return False

if __name__ == '__main__':
    cmd = sys.argv[1]
    if cmd == 'tap':
        ok = tap_text(sys.argv[2])
        sys.exit(0 if ok else 1)
    elif cmd == 'shot':
        shot(sys.argv[2])
    elif cmd == 'dump':
        print(dump()[:3000])
    elif cmd == 'find':
        xml = dump()
        print(find_bounds(xml, sys.argv[2]))
