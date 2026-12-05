# Renders launcher-icon candidates at real pixel sizes into one comparison sheet.
# Run: python make_icon_comparison.py  ->  icon-comparison.png
import math
from PIL import Image, ImageDraw

S = 1024.0  # master canvas

def qbez(p0, p1, p2, n=48):
    pts = []
    for i in range(1, n + 1):
        t = i / n
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]
        pts.append((x, y))
    return pts

def cbez(p0, p1, p2, p3, n=64):
    pts = []
    for i in range(1, n + 1):
        t = i / n
        mt = 1 - t
        x = mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0]
        y = mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1]
        pts.append((x, y))
    return pts

def spark_pts():
    pts = [(512, 320)]
    pts += qbez((512, 320), (540, 484), (704, 512))
    pts += qbez((704, 512), (540, 540), (512, 704))
    pts += qbez((512, 704), (484, 540), (320, 512))
    pts += qbez((320, 512), (484, 484), (512, 320))
    return pts

def wave_pts():
    pts = [(1024, 150)]
    pts += cbez((1024, 150), (800, 170), (640, 300), (560, 440))
    pts += cbez((560, 440), (500, 540), (460, 680), (300, 700))
    pts += cbez((300, 700), (160, 716), (60, 760), (0, 820))
    pts += [(0, 1024), (1024, 1024)]
    return pts

def hex2rgb(h):
    return tuple(int(h[i:i+2], 16) for i in (1, 3, 5))

def make_spark_icon(bg, wave, spark, use_wave=True):
    img = Image.new("RGB", (1024, 1024), hex2rgb(bg))
    d = ImageDraw.Draw(img)
    if use_wave:
        d.polygon(wave_pts(), fill=hex2rgb(wave))
    d.polygon(spark_pts(), fill=hex2rgb(spark))
    return img

def circle_mask(size):
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([0, 0, size - 1, size - 1], fill=255)
    return m

def squircle_mask(size):
    # iOS-ish rounded rect, radius ~22.37% of size
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    r = int(size * 0.2237)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=r, fill=255)
    return m

def paste_masked(sheet, icon, x, y, size, mask_fn):
    small = icon.resize((size, size), Image.LANCZOS)
    mask = mask_fn(size)
    # upscale mask for smoother edges: draw at 4x then downscale
    big = mask.resize((size * 4, size * 4), Image.NEAREST).resize((size, size), Image.LANCZOS)
    sheet.paste(small, (x, y), big)

current = Image.open(r"C:\dev\mood-project\mood\assets\brand\icon-1024.png").convert("RGB")

candidates = [
    ("1. Текущая (арт)", current),
    ("2. Искра белая (Клод v1)", make_spark_icon("#F0E4E1", "#E4C3C0", "#FFFFFF")),
    ("3. Искра #8F4E55 (Клод v2)", make_spark_icon("#F0E4E1", "#E4C3C0", "#8F4E55")),
    ("4. Искра #8F4E55 без волны", make_spark_icon("#F0E4E1", "#E4C3C0", "#8F4E55", use_wave=False)),
]

SIZES = [192, 96, 48]
BGS = [("#E8E8EA", "светлый лаунчер"), ("#2A2A2E", "тёмный лаунчер")]

cell_pad = 28
label_w = 250
col_w = 192 + cell_pad
row_h = 192 + 46
# layout: for each candidate row: for each bg: for each size: circle + squircle
# simpler: two big sections (light launcher, dark launcher), rows = candidates, cols = sizes x2 masks
sec_w = label_w + len(SIZES) * 2 * (192 // 2 + cell_pad)
# use fixed per-cell box of max size
cellbox = 200
sec_w = label_w + len(SIZES) * 2 * cellbox + 40
W = sec_w
H = 60 + len(BGS) * (len(candidates) * (cellbox + 34) + 46)

sheet = Image.new("RGB", (W, H), (245, 245, 246))
d = ImageDraw.Draw(sheet)

try:
    from PIL import ImageFont
    font = ImageFont.truetype("segoeui.ttf", 20)
    font_b = ImageFont.truetype("segoeui.ttf", 26)
    font_s = ImageFont.truetype("segoeui.ttf", 15)
except Exception:
    font = font_b = font_s = ImageFont.load_default()

y = 16
d.text((label_w, y), "Mood — сравнение иконок в реальных размерах (круг = Android, скругление = iOS)", fill=(40, 40, 44), font=font_b)
y += 50

for bg_hex, bg_name in BGS:
    d.text((16, y), "Фон: " + bg_name, fill=(40, 40, 44), font=font_b)
    y += 36
    # column headers
    x = label_w
    for sz in SIZES:
        d.text((x + cellbox // 2 - 30, y, ), "%dpx" % sz, fill=(40, 40, 44), font=font)
        x += cellbox * 2
    y += 28
    for name, icon in candidates:
        # label
        d.text((16, y + cellbox // 2 - 10), name, fill=(40, 40, 44), font=font)
        x = label_w
        for sz in SIZES:
            # launcher bg tile - circle mask
            tile = Image.new("RGB", (cellbox, cellbox), hex2rgb(bg_hex))
            sheet.paste(tile, (x, y))
            cx = x + (cellbox - sz) // 2
            cy = y + (cellbox - sz) // 2
            paste_masked(sheet, icon, cx, cy, sz, circle_mask)
            x += cellbox
            # squircle
            tile2 = Image.new("RGB", (cellbox, cellbox), hex2rgb(bg_hex))
            sheet.paste(tile2, (x, y))
            cx = x + (cellbox - sz) // 2
            cy = y + (cellbox - sz) // 2
            paste_masked(sheet, icon, cx, cy, sz, squircle_mask)
            x += cellbox
        y += cellbox + 34
    y += 12

out = r"C:\dev\mood-project\mood\docs\design\icon-comparison.png"
sheet.save(out)
print("saved", out, sheet.size)
