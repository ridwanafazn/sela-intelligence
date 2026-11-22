"""Curate the Raka persona captures into 2x web assets and a contact sheet."""

from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "build" / "portfolio-raka"
WELCOME = ROOT / "build" / "portfolio" / "01-welcome.png"
OUT = ROOT / "assets" / "portfolio"
OUT_3X = OUT / "3x"

ASSETS = {
    "01-welcome.png": WELCOME,
    "02-journal-list.png": SOURCE / "03-journal-list.png",
    "03-calendar.png": SOURCE / "04-calendar.png",
    "04-insights-overview.png": SOURCE / "05-insights-list.png",
    "05-insight-weekly.png": SOURCE / "06-insight-weekly.png",
    "06-insight-weekly-evidence.png": SOURCE / "06b-insight-weekly-evidence.png",
    "07-insight-monthly.png": SOURCE / "07-insight-monthly.png",
    "08-journal-detail.png": SOURCE / "09-journal-detail.png",
    "09-journal-editor.png": SOURCE / "10-journal-editor.png",
    "10-memory-list.png": SOURCE / "12-memory-list.png",
    "11-profile.png": SOURCE / "11-profile.png",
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
        image = Image.open(source).convert("RGB")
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
        image = Image.open(ASSETS[name]).convert("RGB")
        image = image.resize((thumb_w, thumb_h), Image.Resampling.LANCZOS)
        x = gap + (index % cols) * (thumb_w + gap)
        y = gap + (index // cols) * (thumb_h + gap)
        sheet.paste(image, (x, y))
    sheet.save(OUT / "contact-sheet.png", optimize=True)

    print(f"wrote {len(ASSETS)} Raka assets at 2x and 3x, plus contact-sheet.png")


if __name__ == "__main__":
    main()
