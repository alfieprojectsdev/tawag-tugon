"""Build the web (PWA) version's data from the Android app's sources.

    uv run --no-project --with pillow python pwa/build.py

Writes, next to this file:
  contacts.json  the contacts from tawag_tugon_app/lib/seed_data.dart, plus
                 the "last checked" date from lib/main.dart
  sw.js          from sw.template.js, with a cache name that changes whenever
                 any served file changes, so phones pick up new numbers
  icons/         app icons (only if missing; needs Pillow)

The Android app is the source of truth: change numbers in seed_data.dart,
then rerun this and redeploy.
"""

import hashlib
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
APP = HERE.parent / "tawag_tugon_app" / "lib"

# Files the service worker caches; also what the cache name is hashed from.
SERVED = [
    "index.html",
    "contacts.json",
    "manifest.webmanifest",
    "icons/icon-192.png",
    "icons/icon-512.png",
    "icons/maskable-512.png",
    "icons/apple-touch-icon.png",
]

FIELDS = ("name", "phone_number", "extension", "ext_pauses", "note", "category", "priority")


def read_contacts() -> list[dict]:
    src = (APP / "seed_data.dart").read_text(encoding="utf-8")
    body = src[src.index("seedContacts = [") :]
    body = body[: body.index("];")]
    contacts = []
    for block in re.findall(r"\{(.*?)\}", body, flags=re.S):
        entry = {}
        for key, value in re.findall(r"'(\w+)':\s*('(?:[^'\\]|\\.)*'|-?\d+)\s*,", block):
            entry[key] = value[1:-1].replace("\\'", "'") if value.startswith("'") else int(value)
        missing = {"name", "phone_number", "category", "priority"} - entry.keys()
        if missing:
            sys.exit(f"seed_data.dart entry {entry.get('name', '?')!r} is missing {sorted(missing)}")
        contacts.append({k: entry[k] for k in FIELDS if k in entry})
    if not contacts:
        sys.exit("No contacts found in seed_data.dart")
    return contacts


def read_checked_on() -> str:
    m = re.search(r"const _checkedOn = '([^']+)';", (APP / "main.dart").read_text(encoding="utf-8"))
    if not m:
        sys.exit("Could not find _checkedOn in main.dart")
    return m.group(1)


def make_icons() -> None:
    icons = HERE / "icons"
    wanted = {
        "icon-192.png": (192, 0.22),
        "icon-512.png": (512, 0.22),
        "apple-touch-icon.png": (180, 0.0),  # iOS rounds the corners itself
        "maskable-512.png": (512, 0.0),      # Android crops to its own shape
    }
    if all((icons / name).exists() for name in wanted):
        return
    from PIL import Image, ImageDraw, ImageFont

    icons.mkdir(exist_ok=True)
    # Any font with the ☎ (U+260E) glyph works; these ship with Windows,
    # macOS and most Linux desktops respectively.
    candidates = [
        Path("C:/Windows/Fonts/seguisym.ttf"),
        Path("/System/Library/Fonts/Apple Symbols.ttf"),
        Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
    ]
    font_path = next((p for p in candidates if p.exists()), None)
    if font_path is None:
        sys.exit("No font with the ☎ glyph found; add one to make_icons() or copy the icons from git.")
    for name, (size, radius) in wanted.items():
        img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        draw = ImageDraw.Draw(img)
        draw.rounded_rectangle([0, 0, size - 1, size - 1], radius=int(size * radius), fill="#B3261E")
        # Maskable icons keep the glyph inside the central 80% safe zone.
        glyph_size = int(size * (0.46 if name.startswith("maskable") else 0.56))
        font = ImageFont.truetype(str(font_path), glyph_size)
        draw.text((size / 2, size / 2), "\u260E", font=font, fill="white", anchor="mm")
        img.save(icons / name)


def main() -> None:
    contacts = read_contacts()
    data = {"checked_on": read_checked_on(), "contacts": contacts}
    (HERE / "contacts.json").write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    make_icons()

    digest = hashlib.sha256()
    for rel in SERVED:
        digest.update((HERE / rel).read_bytes())
    version = digest.hexdigest()[:12]
    template = (HERE / "sw.template.js").read_text(encoding="utf-8")
    sw = template.replace("__VERSION__", version).replace("__ASSETS__", json.dumps(["./", *SERVED]))
    (HERE / "sw.js").write_text(sw, encoding="utf-8", newline="\n")
    print(f"{len(contacts)} contacts, checked {data['checked_on']}, cache tawag-tugon-{version}")


if __name__ == "__main__":
    main()
