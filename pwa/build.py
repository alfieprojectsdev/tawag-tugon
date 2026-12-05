"""Build the web (PWA) version's data from the Android app's sources.

    uv run --no-project python pwa/build.py

Icons come from tools/make_icons.py (shared with the Android app).

Writes, next to this file:
  contacts.json  the contacts from tawag_tugon_app/lib/seed_data.dart, plus
                 the "last checked" date from lib/main.dart
  sw.js          from sw.template.js, with a cache name that changes whenever
                 any served file changes, so phones pick up new numbers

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


def check_icons() -> None:
    missing = [rel for rel in SERVED if rel.startswith("icons/") and not (HERE / rel).exists()]
    if missing:
        sys.exit(f"Missing {missing}: run tools/make_icons.py first.")


def main() -> None:
    check_icons()  # before writing anything, so a failed build leaves no half-update
    contacts = read_contacts()
    data = {"checked_on": read_checked_on(), "contacts": contacts}
    (HERE / "contacts.json").write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")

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
