#!/usr/bin/env python3
"""Generate the SELA app icon set.

Concept: two matte page-like fields separated by a deliberate interval (sela),
in white on a flat cobalt field. No text, no gradient, no gloss, no dot.
Reproduce with: python tool/generate_app_icon.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "android" / "app" / "src" / "main" / "res"
BRAND = ROOT / "assets" / "branding"

COBALT = (26, 71, 209, 255)  # AppColors.primary
WHITE = (255, 255, 255, 255)

MASTER = 1024
SCALE = 2
CANVAS = MASTER * SCALE


def _leaf_points(mirror: bool) -> list[tuple[int, int]]:
    # Keep a deliberate but tighter central interval so the two forms read as
    # one mark without a wide gap. The angled top/bottom edges keep it from
    # reading as a pause icon.
    points = [
        (300, 356),
        (476, 292),
        (490, 340),
        (490, 684),
        (476, 732),
        (300, 668),
    ]
    if mirror:
        points = [(1024 - x, y) for x, y in points]
    # Scale the mark around the icon center for a confident launcher presence.
    return [(512 + (x - 512) * 1.22, 512 + (y - 512) * 1.22) for x, y in points]


def draw_mark(size: int = CANVAS) -> Image.Image:
    scale = size / 1024
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    for mirror in (False, True):
        points = [(int(x * scale), int(y * scale)) for x, y in _leaf_points(mirror)]
        draw.polygon(points, fill=255)
    # Slightly soften the straight polygon edges into matte, rounded corners.
    mask = mask.filter(ImageFilter.GaussianBlur(int(12 * scale))).point(
        lambda a: 255 if a > 110 else 0
    )
    mark = Image.new("RGBA", (size, size), WHITE)
    mark.putalpha(mask)
    return mark


def square_icon(mark: Image.Image, size: int) -> Image.Image:
    icon = Image.new("RGBA", (size, size), COBALT)
    icon.alpha_composite(mark.resize((size, size), Image.Resampling.LANCZOS))
    return icon


def rounded_icon(mark: Image.Image, size: int, radius_ratio: float = 0.19) -> Image.Image:
    icon = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size - 1, size - 1),
        radius=int(size * radius_ratio),
        fill=255,
    )
    icon.paste(Image.new("RGBA", (size, size), COBALT), (0, 0), mask)
    icon.alpha_composite(mark.resize((size, size), Image.Resampling.LANCZOS))
    icon.putalpha(mask)
    return icon


def round_icon(mark: Image.Image, size: int) -> Image.Image:
    icon = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, size - 1, size - 1), fill=255)
    icon.paste(Image.new("RGBA", (size, size), COBALT), (0, 0), mask)
    icon.alpha_composite(mark.resize((size, size), Image.Resampling.LANCZOS))
    icon.putalpha(mask)
    return icon


def main() -> None:
    mark = draw_mark()
    BRAND.mkdir(parents=True, exist_ok=True)

    for density, pixels in {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }.items():
        folder = RES / f"mipmap-{density}"
        folder.mkdir(parents=True, exist_ok=True)
        square_icon(mark, pixels).save(folder / "ic_launcher.png")
        round_icon(mark, pixels).save(folder / "ic_launcher_round.png")

    square_icon(mark, MASTER).save(BRAND / "sela_app_icon.png")
    rounded_icon(mark, MASTER).save(BRAND / "sela_app_icon_rounded.png")
    round_icon(mark, MASTER).save(BRAND / "sela_app_icon_round.png")

    # Adaptive foreground: transparent white mark, cobalt background in XML.
    foreground = RES / "drawable-nodpi" / "ic_launcher_foreground.png"
    foreground.parent.mkdir(parents=True, exist_ok=True)
    mark.resize((432, 432), Image.Resampling.LANCZOS).save(foreground)

    old_vector = RES / "drawable" / "ic_launcher_foreground.xml"
    if old_vector.exists():
        old_vector.unlink()

    print("Generated SELA cobalt icon set.")


if __name__ == "__main__":
    main()
