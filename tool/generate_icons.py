#!/usr/bin/env python3
"""Brand-asset generator for Mood.

The canonical artwork is assets/brand/mood-icon-artwork.jpg, supplied as a
rounded-square rendering on a black matte. This script removes that matte,
reconstructs the corner pixels for full-bleed uses, and writes the icon family:

  assets/brand/icon-1024.png              full-bleed store/legacy source
  assets/brand/icon-foreground.png        adaptive-icon foreground
  assets/brand/icon-monochrome.png        sparkle silhouette for themed icons
  assets/brand/splash-icon.png            rounded artwork on transparency
  assets/brand/splash-icon-android12.png  full artwork for the Android 12 mask
  android/app/src/main/res/mipmap-*/ic_launcher_round.png

After running this script, regenerate the standard Android launcher densities
with: dart run flutter_launcher_icons
"""

from PIL import Image, ImageDraw, ImageFilter
import os

import numpy as np

try:
    from scipy.ndimage import binary_dilation, distance_transform_edt
except ImportError:  # pragma: no cover - this machine has scipy; fallback below.
    binary_dilation = None
    distance_transform_edt = None

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
BRAND_DIR = os.path.join(ROOT, "assets", "brand")
RES_DIR = os.path.join(ROOT, "android", "app", "src", "main", "res")
ARTWORK = os.path.join(BRAND_DIR, "mood-icon-artwork.jpg")

# Pixels outside the supplied rounded artwork are black. Everything in the
# artwork itself is a pale pink/white, so this threshold only affects the matte
# and its anti-aliased edge.
MATTE_THRESHOLD = 24


def load_artwork():
    """Return (full_bleed_rgba, rounded_rgba) reconstructed from the JPEG."""
    source = Image.open(ARTWORK).convert("RGB")
    rgb = np.asarray(source).copy()
    luminance = rgb.mean(axis=2)
    core_matte = luminance < MATTE_THRESHOLD

    # Include the dark JPEG transition rim in the reconstructed region. The
    # nearest-neighbour fill is then heavily blurred inside that region, which
    # continues the artwork's broad colour fields without radial streaks.
    if binary_dilation is not None:
        fill_region = binary_dilation(core_matte, iterations=10)
    else:  # approximate ten one-pixel dilations with PIL
        fill_mask = Image.fromarray(np.where(core_matte, 255, 0).astype(np.uint8), "L")
        for _ in range(10):
            fill_mask = fill_mask.filter(ImageFilter.MaxFilter(3))
        fill_region = np.asarray(fill_mask) > 0

    if distance_transform_edt is not None:
        _, indices = distance_transform_edt(fill_region, return_indices=True)
        nearest = rgb[indices[0], indices[1]]
    else:
        # Dependency-free fallback: iterative neighbour diffusion. Slower, but
        # only used by this offline asset generator.
        nearest = rgb.astype(np.float32)
        known = ~fill_region
        for _ in range(700):
            if known.all():
                break
            padded = np.pad(nearest, ((1, 1), (1, 1), (0, 0)), mode="edge")
            known_pad = np.pad(known, ((1, 1), (1, 1)), mode="edge")
            total = np.zeros_like(nearest)
            count = np.zeros(known.shape, dtype=np.float32)
            for dy, dx in ((0, 1), (2, 1), (1, 0), (1, 2)):
                total += padded[dy:dy + known.shape[0], dx:dx + known.shape[1]]
                count += known_pad[dy:dy + known.shape[0], dx:dx + known.shape[1]].astype(np.float32)
            unknown = ~known
            fillable = unknown & (count > 0)
            nearest[fillable] = total[fillable] / count[fillable, None]
            known[fillable] = True
        nearest = np.clip(nearest, 0, 255).astype(np.uint8)

    blurred = np.asarray(Image.fromarray(nearest, "RGB").filter(ImageFilter.GaussianBlur(24)))
    filled = nearest.copy()
    filled[fill_region] = blurred[fill_region]

    # Keep authentic pixels everywhere outside the reconstructed matte. Derive
    # the rounded alpha from the core matte, eroding two pixels of JPEG fringe
    # before feathering the edge.
    authentic = ~fill_region
    filled[authentic] = rgb[authentic]

    valid = ~core_matte
    mask = Image.fromarray(np.where(valid, 255, 0).astype(np.uint8), "L")
    mask = mask.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(1.1))

    full = Image.fromarray(filled, "RGB").convert("RGBA")
    rounded = full.copy()
    rounded.putalpha(mask)
    return full, rounded


def fitted_plate(rounded, canvas_size, fill_ratio):
    """Centre the rounded artwork on a transparent square canvas."""
    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    plate_size = round(canvas_size * fill_ratio)
    plate = rounded.resize((plate_size, plate_size), Image.LANCZOS)
    offset = (canvas_size - plate_size) // 2
    canvas.alpha_composite(plate, (offset, offset))
    return canvas


def quadratic(p0, p1, p2, steps=16):
    for index in range(steps + 1):
        t = index / steps
        mt = 1 - t
        yield (
            mt * mt * p0[0] + 2 * mt * t * p1[0] + t * t * p2[0],
            mt * mt * p0[1] + 2 * mt * t * p1[1] + t * t * p2[1],
        )


def sparkle_polygon(cx, cy, radius):
    """Four-point curved sparkle from docs/design/mood-splash.html."""
    controls = [
        ((0, -1), (0.1, -0.1), (1, 0)),
        ((1, 0), (0.1, 0.1), (0, 1)),
        ((0, 1), (-0.1, 0.1), (-1, 0)),
        ((-1, 0), (-0.1, -0.1), (0, -1)),
    ]
    points = []
    for p0, p1, p2 in controls:
        for x, y in quadratic(p0, p1, p2):
            points.append((cx + x * radius, cy + y * radius))
    return points


def render_monochrome(size):
    """White sparkle silhouette inside the adaptive-icon safe zone."""
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.polygon(
        sparkle_polygon(size / 2, size / 2, size * 0.19),
        fill=(255, 255, 255, 255),
    )
    return image


def render_round_icon(full, size):
    """Circular legacy launcher icon."""
    icon = full.resize((size, size), Image.LANCZOS)
    scale = 4
    mask = Image.new("L", (size * scale, size * scale), 0)
    draw = ImageDraw.Draw(mask)
    draw.ellipse((0, 0, size * scale - 1, size * scale - 1), fill=255)
    mask = mask.resize((size, size), Image.LANCZOS)
    output = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    output.paste(icon, (0, 0), mask)
    return output


def write_round_densities(full):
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
        render_round_icon(full, size).save(path)
        print(f"wrote {os.path.relpath(path, ROOT)} ({size}x{size})")


def main():
    os.makedirs(BRAND_DIR, exist_ok=True)
    full, rounded = load_artwork()

    outputs = {
        "icon-1024.png": full.resize((1024, 1024), Image.LANCZOS),
        # The foreground deliberately reaches the canvas edges: the launcher
        # applies the adaptive mask, while the central sparkle remains safely
        # inside the inner 66% zone.
        "icon-foreground.png": rounded.resize((1024, 1024), Image.LANCZOS),
        "icon-monochrome.png": render_monochrome(1024),
        "splash-icon.png": fitted_plate(rounded, 1152, 0.72),
        # Android 12 applies its own circular mask. Full-bleed artwork keeps the
        # central sparkle legible instead of shrinking the complete icon twice.
        "splash-icon-android12.png": full.resize((1152, 1152), Image.LANCZOS),
    }
    for name, image in outputs.items():
        path = os.path.join(BRAND_DIR, name)
        image.save(path)
        print(f"wrote {os.path.relpath(path, ROOT)} ({image.width}x{image.height})")

    write_round_densities(full)


if __name__ == "__main__":
    main()
