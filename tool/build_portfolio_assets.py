"""Curate the best 3x captures into 2x web assets and a contact sheet."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "build" / "portfolio"
OUT = ROOT / "assets" / "portfolio"
OUT_3X = OUT / "3x"

ASSETS = {
    "01-welcome.png": "01-welcome.png",
    "02-journal-list.png": "03-journal-list.png",
    "03-calendar.png": "04-calendar.png",
    "04-insights-overview.png": "05-insights-list.png",
    "05-insight-weekly.png": "06-insight-weekly.png",
    "06-insight-weekly-evidence.png": "05c-insight-weekly-evidence.png",
    "07-insight-monthly.png": "07-insight-monthly.png",
    "08-journal-detail.png": "09-journal-detail.png",
    "09-journal-editor.png": "10-journal-editor.png",
    "10-memory-list.png": "12-memory-list.png",
    "11-profile.png": "11-profile.png",
}

CONTACT = [
    "01-welcome.png",
    "02-journal-list.png",
    "03-calendar.png",
    "05-insight-weekly.png",
    "07-insight-monthly.png",
    "11-profile.png",
]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    OUT_3X.mkdir(parents=True, exist_ok=True)

    for target, source in ASSETS.items():
        image = Image.open(SOURCE / source).convert("RGB")
        image.resize((780, 1688), Image.Resampling.LANCZOS).save(
            OUT / target, optimize=True
        )
        image.save(OUT_3X / target, optimize=True)

    thumb_w, thumb_h = 390, 844
    gap = 24
    cols = 3
    rows = 2
    sheet = Image.new(
        "RGB",
        (
            cols * thumb_w + (cols + 1) * gap,
            rows * thumb_h + (rows + 1) * gap,
        ),
        (246, 247, 251),
    )
    for index, name in enumerate(CONTACT):
        image = Image.open(SOURCE / ASSETS[name]).convert("RGB")
        image = image.resize((thumb_w, thumb_h), Image.Resampling.LANCZOS)
        x = gap + (index % cols) * (thumb_w + gap)
        y = gap + (index // cols) * (thumb_h + gap)
        sheet.paste(image, (x, y))
    sheet.save(OUT / "contact-sheet.png", optimize=True)

    print(f"wrote {len(ASSETS)} assets at 2x and 3x, plus contact-sheet.png")


if __name__ == "__main__":
    main()
