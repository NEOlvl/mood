#!/usr/bin/env python3
"""Deterministic brand-asset generator for Mood.

Renders the app icon family from the TZ 7 palette with PIL only:

  assets/brand/icon-1024.png            full-bleed plate, no transparency (stores)
  assets/brand/icon-foreground.png      adaptive-icon foreground (transparent,
                                        disc + ribbon inside the 66% safe zone)
  assets/brand/icon-monochrome.png      white ribbon silhouette on transparency
                                        (Android themed icons)
  assets/brand/splash-icon.png          rounded plate + ribbon for the splash
  assets/brand/splash-icon-android12.png  variant sized for the Android 12
                                        circular splash mask

Design source: the prototype favicon -- bookmark #F0CBA0 on a plate #D9A9A6
(mood.html <link rel="icon">). Ribbon geometry keeps the favicon proportions:
width 20/64 of the plate, top at 12/64, bottom at 52/64, notch depth 7/64.

Run: python tool/generate_icons.py
"""

from PIL import Image, ImageDraw, ImageFilter
import os

# TZ 7 palette
PLATE = (217, 169, 166, 255)      # #D9A9A6
RIBBON = (240, 203, 160, 255)     # #F0CBA0
ACCENT = (143, 78, 85, 255)       # #8F4E55
TRANSPARENT = (0, 0, 0, 0)

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "brand")

# Render at 4x and downscale for clean anti-aliased edges.
SS = 4


def lerp_color(c1, c2, t):
    return tuple(round(a + (b - a) * t) for a, b in zip(c1, c2))


def shade(color, factor):
    """Darken an RGBA color by a multiplier, keeping alpha."""
    return (round(color[0] * factor), round(color[1] * factor),
            round(color[2] * factor), color[3])


def ribbon_polygon(cx, top, width, height, notch):
    """Bookmark ribbon with a triangular notch cut at the bottom."""
    x1 = cx - width / 2
    x2 = cx + width / 2
    y2 = top + height
    return [
        (x1, top),
        (x2, top),
        (x2, y2),
        (cx, y2 - notch),
        (x1, y2),
    ]


def expand_polygon(points, cx, cy, scale):
    """Scale a polygon around a center point (for a thin edge silhouette)."""
    return [
        (cx + (x - cx) * scale, cy + (y - cy) * scale) for x, y in points
    ]


def vertical_gradient(size, box, color_top, color_bottom, radius=0):
    """RGBA image of `size` with a rounded rect filled by a subtle vertical
    gradient from color_top to color_bottom. `box` is (x, y, w, h)."""
    img = Image.new("RGBA", (size, size), TRANSPARENT)
    bx, by, bw, bh = box
    grad = Image.new("RGBA", (int(bw), int(bh)), TRANSPARENT)
    for y in range(int(bh)):
        t = y / max(int(bh) - 1, 1)
        # ease the shading toward the bottom so the top stays flat
        row = lerp_color(color_top, color_bottom, t * t)
        ImageDraw.Draw(grad).line([(0, y), (int(bw), y)], fill=row)
    mask = Image.new("L", (int(bw), int(bh)), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, int(bw) - 1, int(bh) - 1], radius=radius, fill=255
    )
    img.paste(grad, (int(bx), int(by)), mask)
    return img


def draw_ribbon(base, cx, top, width, height, notch, edge=True):
    """Draw the bookmark ribbon with soft accent shadow, thin accent edge
    and a subtle vertical shading, composited onto `base`."""
    size = base.width
    pts = ribbon_polygon(cx, top, width, height, notch)

    # soft drop shadow in the accent color
    shadow = Image.new("RGBA", (size, size), TRANSPARENT)
    offset = size * 0.012
    shifted = [(x, y + offset) for x, y in pts]
    ImageDraw.Draw(shadow).polygon(shifted, fill=shade(ACCENT, 1.0)[:3] + (90,))
    shadow = shadow.filter(ImageFilter.GaussianBlur(size * 0.008))
    base.alpha_composite(shadow)

    # thin accent edge: slightly enlarged silhouette behind the ribbon
    if edge:
        cy = top + height / 2
        edge_pts = expand_polygon(pts, cx, cy, 1.045)
        edge_layer = Image.new("RGBA", (size, size), TRANSPARENT)
        ImageDraw.Draw(edge_layer).polygon(edge_pts, fill=ACCENT)
        base.alpha_composite(edge_layer)

    # ribbon body with a subtle vertical shading
    ribbon = Image.new("RGBA", (size, size), TRANSPARENT)
    grad = Image.new("RGBA", (size, size), TRANSPARENT)
    for y in range(int(top), int(top + height)):
        t = (y - top) / max(height - 1, 1)
        row = lerp_color(RIBBON, shade(RIBBON, 0.94), t)
        ImageDraw.Draw(grad).line([(0, y), (size, y)], fill=row)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    ribbon.paste(grad, (0, 0), mask)
    base.alpha_composite(ribbon)


def render_full_icon(size):
    """Full-bleed plate filling the whole canvas (stores apply their own
    corner masking), ribbon centred per the favicon proportions."""
    canvas = size * SS
    img = vertical_gradient(
        canvas,
        (0, 0, canvas, canvas),
        PLATE,
        shade(PLATE, 0.90),
        radius=0,
    )
    draw_ribbon(
        img,
        cx=canvas / 2,
        top=canvas * 12 / 64,
        width=canvas * 20 / 64,
        height=canvas * 40 / 64,
        notch=canvas * 7 / 64,
    )
    return img.resize((size, size), Image.LANCZOS)


def render_foreground(size):
    """Adaptive-icon foreground: transparency outside, a plate-coloured disc
    plus the ribbon inside the central safe zone (66% diameter)."""
    canvas = size * SS
    img = Image.new("RGBA", (canvas, canvas), TRANSPARENT)

    # disc: 66% safe-zone diameter, gently shaded so it reads against the
    # flat adaptive background layer of the same plate colour
    d = canvas * 0.66
    x0 = (canvas - d) / 2
    disc = vertical_gradient(
        canvas,
        (x0, x0, d, d),
        shade(PLATE, 1.0),
        shade(PLATE, 0.88),
        radius=d / 2,
    )
    img.alpha_composite(disc)

    # ribbon scaled to sit comfortably inside the disc
    scale = 0.66 / 1.15  # ribbon occupies ~57% of the canvas height
    draw_ribbon(
        img,
        cx=canvas / 2,
        top=canvas * (0.5 - (40 / 64) * scale / 2) - canvas * 0.01,
        width=canvas * (20 / 64) * scale,
        height=canvas * (40 / 64) * scale,
        notch=canvas * (7 / 64) * scale,
    )
    return img.resize((size, size), Image.LANCZOS)


def render_monochrome(size):
    """White ribbon silhouette on transparency for Android themed icons.
    Kept inside the central safe zone like the foreground."""
    canvas = size * SS
    img = Image.new("RGBA", (canvas, canvas), TRANSPARENT)
    scale = 0.66 / 1.15
    pts = ribbon_polygon(
        cx=canvas / 2,
        top=canvas * (0.5 - (40 / 64) * scale / 2) - canvas * 0.01,
        width=canvas * (20 / 64) * scale,
        height=canvas * (40 / 64) * scale,
        notch=canvas * (7 / 64) * scale,
    )
    ImageDraw.Draw(img).polygon(pts, fill=(255, 255, 255, 255))
    return img.resize((size, size), Image.LANCZOS)


def render_splash(size, corner_ratio, fill_ratio):
    """Rounded plate with ribbon on transparency, for splash screens.
    `fill_ratio` is how much of the canvas the plate occupies."""
    canvas = size * SS
    img = Image.new("RGBA", (canvas, canvas), TRANSPARENT)
    plate = canvas * fill_ratio
    x0 = (canvas - plate) / 2
    grad = vertical_gradient(
        canvas,
        (x0, x0, plate, plate),
        PLATE,
        shade(PLATE, 0.90),
        radius=plate * corner_ratio,
    )
    img.alpha_composite(grad)
    draw_ribbon(
        img,
        cx=canvas / 2,
        top=x0 + plate * 12 / 64,
        width=plate * 20 / 64,
        height=plate * 40 / 64,
        notch=plate * 7 / 64,
    )
    return img.resize((size, size), Image.LANCZOS)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)

    outputs = {
        "icon-1024.png": render_full_icon(1024),
        "icon-foreground.png": render_foreground(1024),
        "icon-monochrome.png": render_monochrome(1024),
        # splash: rounded plate (favicon radius 14/64) on transparency
        "splash-icon.png": render_splash(1152, corner_ratio=14 / 64, fill_ratio=0.72),
        # Android 12 masks the splash icon into a circle; keep the artwork
        # inside the inner ~2/3 of the canvas
        "splash-icon-android12.png": render_splash(1152, corner_ratio=14 / 64, fill_ratio=0.55),
    }
    for name, img in outputs.items():
        path = os.path.join(OUT_DIR, name)
        img.save(path)
        print(f"wrote {os.path.relpath(path)} ({img.width}x{img.height})")


if __name__ == "__main__":
    main()
