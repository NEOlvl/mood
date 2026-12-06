#!/usr/bin/env python3
"""Brand-asset generator for Mood.

The artwork is fully procedural: a four-point spark over a tonal wave,
per the design spec in docs/design/theme-spec.md (variant 3: colored spark
with wave). No source bitmap is required. The script writes the icon family
for every launcher-icon slot:

  assets/brand/icon-1024.png               master of the default slot (store/legacy)
  assets/brand/icon-foreground.png         adaptive-icon foreground (default slot)
  assets/brand/icon-monochrome.png         sparkle silhouette for themed icons
  assets/brand/splash-icon.png             rounded plate on transparency
  assets/brand/splash-icon-android12.png   full artwork for the Android 12 mask
  assets/brand/slots/icon-<slot>-1024.png  master artwork of each icon slot
  assets/brand/slots/icon-<slot>-foreground.png
  android/app/src/main/res/mipmap-*/ic_launcher_round.png

Slot colors come from MoodAppIconCatalog (lib/presentation/theme/app_icon_catalog.dart);
the wave is a subtle tonal shift of the slot background.

After running this script, regenerate the standard Android launcher densities
with: dart run flutter_launcher_icons
Then re-remove the inset wrappers in mipmap-anydpi-v26/ic_launcher.xml (the
foreground is already edge-to-edge adaptive artwork).
"""

from PIL import Image, ImageDraw, ImageFont
import os

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
BRAND_DIR = os.path.join(ROOT, "assets", "brand")
SLOTS_DIR = os.path.join(BRAND_DIR, "slots")
RES_DIR = os.path.join(ROOT, "android", "app", "src", "main", "res")

# Launcher icon slots: id -> (background, wave, spark)
SLOTS = {
    "default": ("#F0E4E1", "#E4C3C0", "#8F4E55"),
    "powder-alt": ("#D9A9A6", "#C89694", "#7B2741"),
    "light": ("#FFFFFF", "#F0E9E2", "#A75F37"),
    "dark": ("#1B1D22", "#26292F", "#F4F4F5"),
    # Native splash compositions in the current cool application palette.
    # These are intentionally separate from launcher-icon slots: changing the
    # splash must not silently change the user's selected launcher artwork.
    "splash-light": ("#F5F7F9", "#DCE5EE", "#2A3947"),
    "splash-dark": ("#0F1318", "#1D2833", "#DCE5EE"),
}


def hex2rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def quadratic(p0, p1, p2, steps=24):
    for index in range(1, steps + 1):
        t = index / steps
        mt = 1 - t
        yield (
            mt * mt * p0[0] + 2 * mt * t * p1[0] + t * t * p2[0],
            mt * mt * p0[1] + 2 * mt * t * p1[1] + t * t * p2[1],
        )


def cubic(p0, p1, p2, p3, steps=32):
    for index in range(1, steps + 1):
        t = index / steps
        mt = 1 - t
        yield (
            mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0],
            mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1],
        )


def spark_polygon(size):
    """Four-point spark from the design spec, centred in the safe zone.

    Canonical path (1024 canvas): M512 320Q540 484 704 512Q540 540 512 704
    Q484 540 320 512Q484 484 512 320Z — the extremities sit at radius 192,
    well inside the adaptive-icon safe circle (radius 338).
    """
    scale = size / 1024.0
    pts = [(512 * scale, 320 * scale)]
    segments = [
        ((512, 320), (540, 484), (704, 512)),
        ((704, 512), (540, 540), (512, 704)),
        ((512, 704), (484, 540), (320, 512)),
        ((320, 512), (484, 484), (512, 320)),
    ]
    for p0, p1, p2 in segments:
        pts += [(x * scale, y * scale) for x, y in quadratic(p0, p1, p2)]
    return pts


def wave_polygon(size):
    """Tonal wave sweeping the lower half of the canvas (spec path WV)."""
    scale = size / 1024.0
    pts = [(1024 * scale, 150 * scale)]
    segments = [
        ((1024, 150), (800, 170), (640, 300), (560, 440)),
        ((560, 440), (500, 540), (460, 680), (300, 700)),
        ((300, 700), (160, 716), (60, 760), (0, 820)),
    ]
    for p0, p1, p2, p3 in segments:
        pts += [(x * scale, y * scale) for x, y in cubic(p0, p1, p2, p3)]
    pts += [(0, size), (size, size)]
    return pts


def render_master(slot_id, size):
    """Full-bleed opaque composition: background, wave, spark."""
    bg, wave, spark = SLOTS[slot_id]
    scale = 4  # supersampling for clean edges
    big = Image.new("RGB", (size * scale, size * scale), hex2rgb(bg))
    draw = ImageDraw.Draw(big)
    draw.polygon(wave_polygon(size * scale), fill=hex2rgb(wave))
    draw.polygon(spark_polygon(size * scale), fill=hex2rgb(spark))
    return big.resize((size, size), Image.LANCZOS)


def render_monochrome(size):
    """Spark silhouette: single color, no background (themed icons)."""
    scale = 4
    big = Image.new("RGBA", (size * scale, size * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(big)
    draw.polygon(spark_polygon(size * scale), fill=(255, 255, 255, 255))
    return big.resize((size, size), Image.LANCZOS)


def rounded_copy(image, radius_ratio=0.2237):
    """iOS-style rounded-rect alpha copy of a square image."""
    size = image.width
    scale = 4
    mask = Image.new("L", (size * scale, size * scale), 0)
    draw = ImageDraw.Draw(mask)
    radius = round(size * scale * radius_ratio)
    draw.rounded_rectangle(
        (0, 0, size * scale - 1, size * scale - 1), radius=radius, fill=255
    )
    mask = mask.resize((size, size), Image.LANCZOS)
    out = image.convert("RGBA")
    out.putalpha(mask)
    return out


def fitted_plate(rounded, canvas_size, fill_ratio):
    """Centre the rounded artwork on a transparent square canvas."""
    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    plate_size = round(canvas_size * fill_ratio)
    plate = rounded.resize((plate_size, plate_size), Image.LANCZOS)
    offset = (canvas_size - plate_size) // 2
    canvas.alpha_composite(plate, (offset, offset))
    return canvas


def render_round_icon(master, size):
    """Circular legacy launcher icon."""
    icon = master.resize((size, size), Image.LANCZOS)
    scale = 4
    mask = Image.new("L", (size * scale, size * scale), 0)
    draw = ImageDraw.Draw(mask)
    draw.ellipse((0, 0, size * scale - 1, size * scale - 1), fill=255)
    mask = mask.resize((size, size), Image.LANCZOS)
    output = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    output.paste(icon, (0, 0), mask)
    return output


def write_round_densities(master):
    densities = {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }
    for density, size in densities.items():
        directory = os.path.join(RES_DIR, f"mipmap-{density}")
        os.makedirs(directory, exist_ok=True)
        path = os.path.join(directory, "ic_launcher_round.png")
        render_round_icon(master, size).save(path)
        print(f"wrote {os.path.relpath(path, ROOT)} ({size}x{size})")


def splash_spark_points(center, radius):
    cx, cy = center
    points = spark_polygon(1024)
    scale = radius / 192.0
    return [(cx + (x - 512) * scale, cy + (y - 512) * scale) for x, y in points]


def vertical_gradient(size, top, bottom):
    width, height = size
    image = Image.new("RGB", size)
    draw = ImageDraw.Draw(image)
    c0, c1 = hex2rgb(top), hex2rgb(bottom)
    for y in range(height):
        ratio = y / max(1, height - 1)
        color = tuple(round(c0[i] * (1 - ratio) + c1[i] * ratio) for i in range(3))
        draw.line((0, y, width, y), fill=color)
    return image


def draw_glow(draw, center, radius, color, alpha):
    r, g, b = hex2rgb(color)
    for step in range(18, 0, -1):
        rr = radius * step / 18
        aa = round(alpha * (step / 18) ** 2)
        x, y = center
        draw.ellipse((x - rr, y - rr, x + rr, y + rr), fill=(r, g, b, aa))


def render_splash_portrait(mode, width=852, height=1846):
    """Full-window static splash artwork in Mood's cool ice/blue-night palette."""
    dark = mode == "dark"
    scale = 2
    w, h = width * scale, height * scale
    if dark:
        top, bottom = "#0F1318", "#151D26"
        blob_a, blob_b = "#1D2833", "#263647"
        line, primary = "#52677C", "#DCE5EE"
        moon, moon_cut = "#DCE5EE", "#0F1318"
        quiet_star = "#EEF4FA"
        word_stroke = "#0F1318"
    else:
        top, bottom = "#F5F7F9", "#E8EEF4"
        blob_a, blob_b = "#D7E2EB", "#C5D4E0"
        line, primary = "#71879B", "#2A3947"
        moon, moon_cut = "#FAFCFE", "#E4ECF3"
        quiet_star = "#FFFFFF"
        word_stroke = "#F5F7F9"
    copper = "#C8956B" if dark else "#A75F37"
    image = vertical_gradient((w, h), top, bottom).convert("RGBA")

    def layer():
        return Image.new("RGBA", (w, h), (0, 0, 0, 0))

    # Cool tonal drifts replace the former rose clouds.
    blobs = layer()
    bd = ImageDraw.Draw(blobs)
    def rgba(hex_color, alpha):
        return (*hex2rgb(hex_color), alpha)
    bd.ellipse((-180*scale, -120*scale, 360*scale, 390*scale), fill=rgba(blob_a, 118 if dark else 145))
    bd.ellipse((-240*scale, -80*scale, 430*scale, 430*scale), fill=rgba(blob_b, 82 if dark else 105))
    bd.ellipse((520*scale, 1080*scale, 1060*scale, 1570*scale), fill=rgba(blob_a, 94 if dark else 120))
    bd.ellipse((180*scale, 1380*scale, 650*scale, 1900*scale), fill=rgba(blob_b, 86 if dark else 110))
    bd.ellipse((610*scale, 1510*scale, 1050*scale, 1930*scale), fill=rgba(blob_a, 92 if dark else 110))
    image.alpha_composite(blobs)

    line_layer = layer()
    ld = ImageDraw.Draw(line_layer)
    # Fine orbital contours, kept quiet so the wordmark remains dominant.
    ld.arc((-60*scale, 20*scale, 600*scale, 470*scale), 280, 92, fill=rgba(line, 150), width=3*scale)
    ld.arc((430*scale, 1375*scale, 950*scale, 1870*scale), 105, 300, fill=rgba(line, 130), width=3*scale)
    image.alpha_composite(line_layer)

    # Crescent moon and cool glow near the lower right.
    moon_layer = layer()
    md = ImageDraw.Draw(moon_layer)
    draw_glow(md, (492*scale, 1415*scale), 220*scale, moon, 92 if dark else 112)
    md.ellipse((352*scale, 1281*scale, 632*scale, 1561*scale), fill=rgba(moon, 225))
    md.ellipse((416*scale, 1262*scale, 676*scale, 1522*scale), fill=rgba(moon_cut, 235))
    image.alpha_composite(moon_layer)

    stars = layer()
    sd = ImageDraw.Draw(stars)
    star_data = [
        ((732, 510), 26, primary, 235), ((700, 1105), 18, primary, 205),
        ((127, 1495), 26, primary, 220), ((103, 665), 18, primary, 190),
        ((227, 157), 15, quiet_star, 220), ((628, 330), 10, quiet_star, 190),
        ((133, 797), 10, quiet_star, 180), ((178, 1226), 10, quiet_star, 180),
        ((672, 1371), 10, quiet_star, 190), ((755, 1189), 9, quiet_star, 175),
        ((310, 1672), 9, quiet_star, 175), ((512, 404), 7, quiet_star, 170),
    ]
    for (x, y), radius, color, alpha in star_data:
        pts = [(px*scale, py*scale) for px, py in splash_spark_points((x, y), radius)]
        sd.polygon(pts, fill=rgba(color, alpha))
    # Copper is only a pinpoint warm accent inside the cold composition.
    for x, y, r in [(688, 208, 5), (158, 496, 4), (143, 1116, 4), (253, 1297, 4), (805, 648, 3)]:
        sd.ellipse(((x-r)*scale, (y-r)*scale, (x+r)*scale, (y+r)*scale), fill=rgba(copper, 190))
    image.alpha_composite(stars)

    # Wordmark, thin orbit, and the brand spark. The canvas coordinates mirror
    # docs/design/mood-splash.html, but the palette is now generated rather
    # than baked into a one-off screenshot.
    word_layer = layer()
    wd = ImageDraw.Draw(word_layer)
    orbit = Image.new("RGBA", (560*scale, 190*scale), (0, 0, 0, 0))
    od = ImageDraw.Draw(orbit)
    od.ellipse((28*scale, 48*scale, 532*scale, 142*scale), outline=rgba(line, 190), width=3*scale)
    orbit = orbit.rotate(-8, expand=True, resample=Image.BICUBIC)
    word_layer.alpha_composite(orbit, (140*scale, 650*scale))
    font_path = os.path.join(ROOT, "assets", "fonts", "CormorantGaramond-Variable.ttf")
    font = ImageFont.truetype(font_path, 126*scale)
    text = "Mood"
    bbox = wd.textbbox((0, 0), text, font=font, stroke_width=8*scale)
    tx = (w - (bbox[2] - bbox[0])) // 2
    ty = 690*scale
    wd.text((tx, ty), text, font=font, fill=rgba(primary, 255),
            stroke_width=8*scale, stroke_fill=rgba(word_stroke, 230))
    pts = [(px*scale, py*scale) for px, py in splash_spark_points((594, 728), 15)]
    wd.polygon(pts, fill=rgba(primary, 255))
    image.alpha_composite(word_layer)

    return image.resize((width, height), Image.LANCZOS).convert("RGB")


def main():
    os.makedirs(BRAND_DIR, exist_ok=True)
    os.makedirs(SLOTS_DIR, exist_ok=True)

    # Per-slot masters + foregrounds, for present and future icon switching.
    for slot_id in ("default", "powder-alt", "light", "dark"):
        master = render_master(slot_id, 1024)
        master.save(os.path.join(SLOTS_DIR, f"icon-{slot_id}-1024.png"))
        # The foreground deliberately reaches the canvas edges: the launcher
        # applies the adaptive mask, while the spark stays inside the inner
        # 66% zone. Corners are transparent so OEM squircle/circle masks never
        # show the square edge.
        foreground = rounded_copy(master).resize((1024, 1024), Image.LANCZOS)
        foreground.save(os.path.join(SLOTS_DIR, f"icon-{slot_id}-foreground.png"))
        print(f"wrote assets/brand/slots/icon-{slot_id}-*.png")

    default_master = render_master("default", 1024)
    default_rounded = rounded_copy(default_master)

    outputs = {
        "icon-1024.png": default_master,
        "icon-foreground.png": default_rounded,
        "icon-monochrome.png": render_monochrome(1024),
        "splash-icon.png": fitted_plate(default_rounded, 1152, 0.72),
        # Android 12 applies its own circular mask. Full-bleed artwork keeps
        # the central spark legible instead of shrinking the icon twice.
        "splash-icon-android12.png": render_master("splash-light", 1152),
        "splash-icon-android12-dark.png": render_master("splash-dark", 1152),
        "splash-screen-portrait.png": render_splash_portrait("light"),
        "splash-screen-portrait-dark.png": render_splash_portrait("dark"),
    }
    for name, image in outputs.items():
        path = os.path.join(BRAND_DIR, name)
        image.save(path)
        print(f"wrote {os.path.relpath(path, ROOT)} ({image.width}x{image.height})")

    write_round_densities(default_master)
    write_slot_resources()


# Non-default icon slots need their own adaptive/legacy resources so the
# AndroidManifest activity-aliases can reference them. Slot ids are converted
# to resource-safe names (powder-alt -> powder_alt).
ALIAS_SLOTS = ("powder-alt", "light", "dark")
FOREGROUND_DENSITIES = {
    "mdpi": 108,
    "hdpi": 162,
    "xhdpi": 216,
    "xxhdpi": 324,
    "xxxhdpi": 432,
}
LEGACY_DENSITIES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}


def resource_name(slot_id):
    return slot_id.replace("-", "_")


def write_slot_resources():
    anydpi = os.path.join(RES_DIR, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    for slot_id in ALIAS_SLOTS:
        res = resource_name(slot_id)
        master = render_master(slot_id, 1024)
        foreground = rounded_copy(master)
        # Adaptive foreground densities: edge-to-edge composition.
        for density, size in FOREGROUND_DENSITIES.items():
            directory = os.path.join(RES_DIR, f"drawable-{density}")
            os.makedirs(directory, exist_ok=True)
            path = os.path.join(directory, f"ic_launcher_{res}_foreground.png")
            foreground.resize((size, size), Image.LANCZOS).save(path)
        # Adaptive icon xml: flat slot background + full composition artwork;
        # monochrome silhouette is shared with the default icon.
        bg, _, _ = SLOTS[slot_id]
        xml = (
            "<?xml version='1.0' encoding='utf-8'?>" + chr(10) +
            "<adaptive-icon xmlns:android='http://schemas.android.com/apk/res/android'>" + chr(10) +
            "  <background android:drawable='@color/ic_launcher_" + res + "_background'/>" + chr(10) +
            "  <foreground android:drawable='@drawable/ic_launcher_" + res + "_foreground'/>" + chr(10) +
            "  <monochrome android:drawable='@drawable/ic_launcher_monochrome'/>" + chr(10) +
            "</adaptive-icon>" + chr(10)
        )
        with open(os.path.join(anydpi, f"ic_launcher_{res}.xml"), "w", encoding="utf-8", newline=chr(10)) as handle:
            handle.write(xml)
        # Legacy square + round mipmaps.
        for density, size in LEGACY_DENSITIES.items():
            directory = os.path.join(RES_DIR, f"mipmap-{density}")
            os.makedirs(directory, exist_ok=True)
            master.resize((size, size), Image.LANCZOS).save(
                os.path.join(directory, f"ic_launcher_{res}.png")
            )
            render_round_icon(master, size).save(
                os.path.join(directory, f"ic_launcher_{res}_round.png")
            )
        print(f"wrote launcher resources for slot {slot_id}")


if __name__ == "__main__":
    main()
