"""Draw the Tawag-Tugon icon and write every size the Android app and the
web version need.

    uv run --no-project --with pillow python tools/make_icons.py

The icon is a white handset with two sound waves (Material Icons'
"phone_in_talk", Apache 2.0) on the app's emergency red: a call going out
and an answer coming back, which is what "tawag-tugon" means. Chrome
(headless) renders the SVG at 1024 px; Pillow scales it down.

Writes:
  tawag_tugon_app/android/app/src/main/res/mipmap-*/ic_launcher.png
      legacy icon, rounded square, for launchers without adaptive icons
  tawag_tugon_app/android/app/src/main/res/mipmap-*/ic_launcher_foreground.png
      adaptive-icon foreground: the glyph alone, inside the 66 dp safe zone
  pwa/icons/*.png
      web app icons: rounded (any), full-bleed (maskable, Apple touch)
"""

import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "tawag_tugon_app" / "android" / "app" / "src" / "main" / "res"
PWA = ROOT / "pwa" / "icons"
RED = "#B3261E"

# Material Icons "phone_in_talk" (filled), 24-unit viewBox.
GLYPH = (
    "M20 15.5c-1.25 0-2.45-.2-3.57-.57-.35-.11-.74-.03-1.02.24l-2.2 2.2"
    "c-2.83-1.44-5.15-3.75-6.59-6.59l2.2-2.21c.28-.26.36-.65.25-1"
    "C8.7 6.45 8.5 5.25 8.5 4c0-.55-.45-1-1-1H4c-.55 0-1 .45-1 1 0 9.39 7.61 17 17 17 "
    ".55 0 1-.45 1-1v-3.5c0-.55-.45-1-1-1zM19 12h2c0-4.97-4.03-9-9-9v2"
    "c3.87 0 7 3.13 7 7zm-4 0h2c0-2.76-2.24-5-5-5v2c1.66 0 3 1.34 3 3z"
)

# The glyph's own extent inside its 24-unit box (3..21 both ways).
GLYPH_MIN, GLYPH_SPAN = 3.0, 18.0


def svg(glyph_fraction: float, background: str) -> str:
    """background: 'rounded', 'square' or 'none'."""
    size = 1024
    span = size * glyph_fraction
    scale = span / GLYPH_SPAN
    offset = (size - span) / 2 - GLYPH_MIN * scale
    if background == "rounded":
        bg = f'<rect width="{size}" height="{size}" rx="{size * 0.22}" fill="{RED}"/>'
    elif background == "square":
        bg = f'<rect width="{size}" height="{size}" fill="{RED}"/>'
    else:
        bg = ""
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">'
        f'{bg}<path fill="#FFFFFF" transform="translate({offset} {offset}) scale({scale})" d="{GLYPH}"/></svg>'
    )


def chrome() -> str:
    for p in (
        r"C:\Program Files\Google\Chrome\Application\chrome.exe",
        r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    ):
        if Path(p).exists():
            return p
    for name in ("google-chrome", "chromium", "chromium-browser"):
        if shutil.which(name):
            return shutil.which(name)
    sys.exit("Chrome not found; it renders the SVG.")


def render(markup: str, out: Path, work: Path) -> Image.Image:
    page = work / f"{out.stem}.html"
    page.write_text(
        f'<!doctype html><html><body style="margin:0;background:transparent">{markup}</body></html>',
        encoding="utf-8",
    )
    subprocess.run(
        [
            chrome(), "--headless=new", "--disable-gpu", "--hide-scrollbars",
            f"--user-data-dir={work / 'profile'}", "--default-background-color=00000000",
            "--window-size=1024,1024", f"--screenshot={out}", page.as_uri(),
        ],
        check=True, capture_output=True,
    )
    return Image.open(out).convert("RGBA")


def save(img: Image.Image, size: int, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path, optimize=True)


def main() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        rounded = render(svg(0.56, "rounded"), work / "rounded.png", work)
        full = render(svg(0.56, "square"), work / "full.png", work)
        maskable = render(svg(0.46, "square"), work / "maskable.png", work)
        # Adaptive icons: 108 dp canvas, launchers show at least the middle
        # 66 dp circle. The handset fills its box's corners, so the box's
        # diagonal must fit: 0.40 * 108 * sqrt(2) = 61 dp.
        foreground = render(svg(0.40, "none"), work / "foreground.png", work)

    densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    for name, factor in densities.items():
        save(rounded, round(48 * factor), RES / f"mipmap-{name}" / "ic_launcher.png")
        save(foreground, round(108 * factor), RES / f"mipmap-{name}" / "ic_launcher_foreground.png")

    save(rounded, 192, PWA / "icon-192.png")
    save(rounded, 512, PWA / "icon-512.png")
    save(maskable, 512, PWA / "maskable-512.png")
    save(full, 180, PWA / "apple-touch-icon.png")
    print("Icons written for", ", ".join(densities), "and pwa/icons")


if __name__ == "__main__":
    main()
