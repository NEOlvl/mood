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

from PIL import Image, ImageDraw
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
    # Not a launcher slot: powder-rose dark composition for the Android 12+
    # dark-mode native splash (spec: splash follows the system brightness).
    "splash-dark": ("#241A1D", "#3A2A30", "#E2A0AC"),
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
        "splash-icon-android12.png": default_master.resize((1152, 1152), Image.LANCZOS),
        "splash-icon-android12-dark.png": render_master("splash-dark", 1152),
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
