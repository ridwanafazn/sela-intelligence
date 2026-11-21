"""Render the SELA launcher icon as a clean, matte vector-like PNG set.

The mark is an open journal seen from above: two rounded pages in periwinkle
and lavender meeting at a navy spine, with one mint dot. No text, no gloss.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "android" / "app" / "src" / "main" / "res"
BRANDING = ROOT / "assets" / "branding"

NAVY = (23, 27, 46, 255)
PERIWINKLE = (175, 195, 255, 255)
LAVENDER = (201, 194, 255, 255)
MINT = (167, 232, 214, 255)

SCALE = 4
SIZE = 1024
CANVAS = SIZE * SCALE


def cubic(p0, p1, p2, p3, steps=96):
    points = []
    for index in range(steps + 1):
        t = index / steps
        u = 1 - t
        x = (
            u * u * u * p0[0]
            + 3 * u * u * t * p1[0]
            + 3 * u * t * t * p2[0]
            + t * t * t * p3[0]
        )
        y = (
            u * u * u * p0[1]
            + 3 * u * u * t * p1[1]
            + 3 * u * t * t * p2[1]
            + t * t * t * p3[1]
        )
        points.append((x, y))
    return points


def scaled(points):
    return [(x * SCALE, y * SCALE) for x, y in points]


def page_path(spine_x, direction):
    """Return a closed polygon for one journal page."""
    sign = direction
    points = [(spine_x, 390)]
    points += cubic(
        (spine_x, 390),
        (spine_x - 52 * sign, 345),
        (spine_x - 142 * sign, 335),
        (spine_x - 212 * sign, 370),
    )[1:]
    points.append((spine_x - 212 * sign, 630))
    points += cubic(
        (spine_x - 212 * sign, 630),
        (spine_x - 212 * sign, 650),
        (spine_x - 197 * sign, 665),
        (spine_x - 177 * sign, 665),
    )[1:]
    points += cubic(
        (spine_x - 177 * sign, 665),
        (spine_x - 112 * sign, 675),
        (spine_x - 42 * sign, 680),
        (spine_x, 700),
    )[1:]
    points.append((spine_x, 390))
    return scaled(points)


def render_master() -> Image.Image:
    image = Image.new("RGBA", (CANVAS, CANVAS), NAVY)
    draw = ImageDraw.Draw(image)
    draw.polygon(page_path(512, 1), fill=PERIWINKLE)
    draw.polygon(page_path(512, -1), fill=LAVENDER)

    # Navy spine with rounded caps.
    spine_width = 14 * SCALE
    draw.line(
        [(512 * SCALE, 404 * SCALE), (512 * SCALE, 690 * SCALE)],
        fill=NAVY,
        width=spine_width,
    )
    for y in (404, 690):
        draw.ellipse(
            [
                (512 * SCALE - spine_width // 2, y * SCALE - spine_width // 2),
                (512 * SCALE + spine_width // 2, y * SCALE + spine_width // 2),
            ],
            fill=NAVY,
        )

    # One mint dot: the small spark of insight.
    radius = 28 * SCALE
    draw.ellipse(
        [
            (512 * SCALE - radius, 286 * SCALE - radius),
            (512 * SCALE + radius, 286 * SCALE + radius),
        ],
        fill=MINT,
    )

    return image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def rounded(image: Image.Image, radius: int) -> Image.Image:
    mask = Image.new("L", image.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, image.width - 1, image.height - 1),
        radius=radius,
        fill=255,
    )
    out = image.copy()
    out.putalpha(mask)
    return out


def circular(image: Image.Image) -> Image.Image:
    mask = Image.new("L", image.size, 0)
    ImageDraw.Draw(mask).ellipse(
        (0, 0, image.width - 1, image.height - 1),
        fill=255,
    )
    out = image.copy()
    out.putalpha(mask)
    return out


def main() -> None:
    master = render_master()
    BRANDING.mkdir(parents=True, exist_ok=True)
    master.save(BRANDING / "sela_app_icon.png")
    rounded(master, 230).save(BRANDING / "sela_app_icon_rounded.png")
    circular(master).save(BRANDING / "sela_app_icon_round.png")

    densities = {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }
    square = rounded(master, 230)
    round_icon = circular(master)
    for density, size in densities.items():
        folder = RES / f"mipmap-{density}"
        folder.mkdir(parents=True, exist_ok=True)
        square.resize((size, size), Image.Resampling.LANCZOS).save(
            folder / "ic_launcher.png"
        )
        round_icon.resize((size, size), Image.Resampling.LANCZOS).save(
            folder / "ic_launcher_round.png"
        )

    web_icons = ROOT / "web" / "icons"
    web_icons.mkdir(parents=True, exist_ok=True)
    master.resize((192, 192), Image.Resampling.LANCZOS).save(
        web_icons / "Icon-192.png"
    )
    master.resize((512, 512), Image.Resampling.LANCZOS).save(
        web_icons / "Icon-512.png"
    )
    master.resize((192, 192), Image.Resampling.LANCZOS).save(
        web_icons / "Icon-maskable-192.png"
    )
    master.resize((512, 512), Image.Resampling.LANCZOS).save(
        web_icons / "Icon-maskable-512.png"
    )
    square.resize((48, 48), Image.Resampling.LANCZOS).save(
        ROOT / "web" / "favicon.png"
    )

    print(
        f"Wrote {BRANDING / 'sela_app_icon.png'}, "
        f"{len(densities)} mipmap sets, and web icons"
    )


if __name__ == "__main__":
    main()
