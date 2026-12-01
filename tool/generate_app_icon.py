#!/usr/bin/env python3
"""Generate the SELA app icon set.

Concept: two matte fields separated by a deliberate gap (sela), one slightly
higher than the other, with a single mint point in the interval. No text, no
gradient, no gloss; depth comes from a soft shadow only.
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "android" / "app" / "src" / "main" / "res"
BRAND = ROOT / "assets" / "branding"

NAVY = (23, 27, 46, 255)
PERIWINKLE = (175, 195, 255, 255)
LAVENDER = (201, 194, 255, 255)
MINT = (167, 232, 214, 255)
SHADOW = (5, 7, 15, 110)

MASTER = 1024
SCALE = 2
CANVAS = MASTER * SCALE


def rounded_block(size: tuple[int, int], radius: int, color: tuple[int, ...]) -> Image.Image:
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius=radius, fill=color)
    return layer


def paste_rotated(
    base: Image.Image,
    block: Image.Image,
    center: tuple[int, int],
    angle: float,
) -> None:
    rotated = block.rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
    x = center[0] - rotated.width // 2
    y = center[1] - rotated.height // 2
    base.alpha_composite(rotated, (x, y))


def draw_mark(size: int = CANVAS) -> Image.Image:
    """Transparent mark with a soft shadow behind the two blocks."""
    mark = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    s = size / 1024

    left = rounded_block(
        (int(190 * s), int(380 * s)), int(68 * s), PERIWINKLE
    )
    right = rounded_block(
        (int(190 * s), int(350 * s)), int(68 * s), LAVENDER
    )
    left_center = (int(388 * s), int(548 * s))
    right_center = (int(636 * s), int(535 * s))

    shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    paste_rotated(shadow, left, (left_center[0], left_center[1] + int(18 * s)), 16)
    paste_rotated(shadow, right, (right_center[0], right_center[1] + int(18 * s)), -16)
    shadow = shadow.filter(ImageFilter.GaussianBlur(int(22 * s)))
    # Keep only the shadow's alpha and use the requested shadow color.
    shadow_alpha = shadow.getchannel("A").point(lambda a: a * 110 // 255)
    shadow_layer = Image.new("RGBA", (size, size), SHADOW)
    shadow_layer.putalpha(shadow_alpha)
    mark.alpha_composite(shadow_layer)

    paste_rotated(mark, left, left_center, 16)
    paste_rotated(mark, right, right_center, -16)

    dot_radius = int(34 * s)
    dot_center = (int(512 * s), int(250 * s))
    draw = ImageDraw.Draw(mark)
    draw.ellipse(
        (
            dot_center[0] - dot_radius,
            dot_center[1] - dot_radius,
            dot_center[0] + dot_radius,
            dot_center[1] + dot_radius,
        ),
        fill=MINT,
    )
    return mark


def square_icon(mark: Image.Image, size: int) -> Image.Image:
    icon = Image.new("RGBA", (size, size), NAVY)
    icon.alpha_composite(mark.resize((size, size), Image.Resampling.LANCZOS))
    return icon


def rounded_icon(mark: Image.Image, size: int, radius_ratio: float = 0.18) -> Image.Image:
    icon = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle(
        (0, 0, size - 1, size - 1),
        radius=int(size * radius_ratio),
        fill=255,
    )
    background = Image.new("RGBA", (size, size), NAVY)
    icon.paste(background, (0, 0), mask)
    icon.alpha_composite(mark.resize((size, size), Image.Resampling.LANCZOS))
    icon.putalpha(mask)
    return icon


def round_icon(mark: Image.Image, size: int) -> Image.Image:
    icon = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    draw.ellipse((0, 0, size - 1, size - 1), fill=255)
    background = Image.new("RGBA", (size, size), NAVY)
    icon.paste(background, (0, 0), mask)
    icon.alpha_composite(mark.resize((size, size), Image.Resampling.LANCZOS))
    icon.putalpha(mask)
    return icon


def main() -> None:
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

    square = square_icon(mark, MASTER)
    rounded = rounded_icon(mark, MASTER)
    round_img = round_icon(mark, MASTER)
    square.save(BRAND / "sela_app_icon.png")
    rounded.save(BRAND / "sela_app_icon_rounded.png")
    round_img.save(BRAND / "sela_app_icon_round.png")

    # Adaptive foreground: transparent, mark in the safe zone.
    foreground = RES / "drawable-nodpi" / "ic_launcher_foreground.png"
    foreground.parent.mkdir(parents=True, exist_ok=True)
    mark.resize((432, 432), Image.Resampling.LANCZOS).save(foreground)

    # Legacy vector foreground would conflict with the bitmap; remove it.
    legacy_vector = RES / "drawable" / "ic_launcher_foreground.xml"
    if legacy_vector.exists():
        legacy_vector.unlink()

    print("Generated SELA icon set.")


if __name__ == "__main__":
    mark = draw_mark()
    main()
