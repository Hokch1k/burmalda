#!/usr/bin/env python3
"""Rebuild catalog.json for Burmalda from sounds/ and optional overrides.json.

Run from anywhere:  python3 scripts/rebuild_catalog.py
Requires: Python 3.9+ and ffprobe (ffmpeg) in PATH.
"""
from __future__ import annotations

import hashlib
import json
import re
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOUNDS_DIR = ROOT / "sounds"
CATALOG_PATH = ROOT / "catalog.json"
OVERRIDES_PATH = ROOT / "overrides.json"

AUDIO_EXTENSIONS = {".mp3", ".m4a", ".wav", ".aac", ".caf"}
ALLOWED_CATEGORIES = {"memes", "mellstroy", "effects", "music", "other"}
DEFAULT_CATEGORY = "memes"
DEFAULT_EMOJI = "🔊"
PALETTES = [
    ["#D9FF63", "#7CFF6B"],
    ["#FF9966", "#FF5E62"],
    ["#56CCF2", "#2F80ED"],
    ["#C471F5", "#FA71CD"],
    ["#F7971E", "#FFD200"],
    ["#43E97B", "#38F9D7"],
    ["#FFD3A5", "#FD6585"],
    ["#A18CD1", "#FBC2EB"],
    ["#FFB75E", "#ED8F03"],
    ["#00C9FF", "#92FE9D"],
]
TRANSLIT = {
    "а": "a", "б": "b", "в": "v", "г": "g", "д": "d", "е": "e", "ё": "e",
    "ж": "zh", "з": "z", "и": "i", "й": "y", "к": "k", "л": "l", "м": "m",
    "н": "n", "о": "o", "п": "p", "р": "r", "с": "s", "т": "t", "у": "u",
    "ф": "f", "х": "h", "ц": "ts", "ч": "ch", "ш": "sh", "щ": "sch",
    "ъ": "", "ы": "y", "ь": "", "э": "e", "ю": "yu", "я": "ya",
    "і": "i", "ї": "yi", "є": "ye", "ґ": "g", "ў": "u",
}


def slugify(value: str) -> str:
    lowered = value.lower()
    transliterated = "".join(TRANSLIT.get(char, char) for char in lowered)
    slug = re.sub(r"[^a-z0-9]+", "-", transliterated).strip("-")
    return slug[:48].strip("-")


def humanize(stem: str) -> str:
    pretty = re.sub(r"[_\-]+", " ", stem)
    pretty = re.sub(r"\s+", " ", pretty).strip()
    if not pretty:
        return "Звук"
    return pretty[0].upper() + pretty[1:]


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def audio_duration(path: Path) -> float:
    try:
        output = subprocess.check_output(
            [
                "ffprobe", "-v", "error",
                "-show_entries", "format=duration",
                "-of", "default=noprint_wrappers=1:nokey=1",
                str(path),
            ],
            text=True,
            stderr=subprocess.DEVNULL,
        ).strip()
        return round(float(output), 2)
    except (OSError, subprocess.CalledProcessError, ValueError) as error:
        print(f"warning: ffprobe failed for {path.name}: {error}", file=sys.stderr)
        return 0.0


def load_json(path: Path, fallback):
    if not path.exists():
        return fallback
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        print(f"warning: cannot read {path.name}: {error}", file=sys.stderr)
        return fallback


def normalize_override(raw: dict) -> dict:
    result = {}
    if not isinstance(raw, dict):
        return result
    for key in ("title", "subtitle", "category", "emoji", "id"):
        value = raw.get(key)
        if isinstance(value, str) and value.strip():
            result[key] = value.strip()
    colors = raw.get("colors")
    if (
        isinstance(colors, list)
        and len(colors) == 2
        and all(isinstance(color, str) and re.fullmatch(r"#[0-9a-fA-F]{6}", color) for color in colors)
    ):
        result["colors"] = [color.upper() for color in colors]
    return result


def main() -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    except (AttributeError, ValueError):
        pass

    SOUNDS_DIR.mkdir(parents=True, exist_ok=True)
    previous_catalog = load_json(CATALOG_PATH, {})
    previous_sounds = previous_catalog.get("sounds") if isinstance(previous_catalog, dict) else []
    previous_by_file = {
        item.get("file"): item
        for item in (previous_sounds or [])
        if isinstance(item, dict) and isinstance(item.get("file"), str)
    }
    raw_overrides = load_json(OVERRIDES_PATH, {})
    if not isinstance(raw_overrides, dict):
        raw_overrides = {}

    files = sorted(
        path
        for path in SOUNDS_DIR.iterdir()
        if path.is_file()
        and path.suffix.lower() in AUDIO_EXTENSIONS
        and not path.name.startswith(".")
    )

    new_sounds = []
    used_ids = set()

    for path in files:
        old = previous_by_file.get(path.name, {})
        override = normalize_override(raw_overrides.get(path.name, {}))

        checksum = sha256_file(path)
        digest = hashlib.sha1(path.name.encode("utf-8")).hexdigest()
        base_id = slugify(override.get("id") or old.get("id") or path.stem) or f"sound-{digest[:8]}"
        candidate = slugify(override.get("id") or old.get("id") or "") or base_id
        if candidate in used_ids:
            candidate = f"{base_id}-{digest[:4]}"
        counter = 2
        while candidate in used_ids:
            candidate = f"{base_id}-{digest[:4]}-{counter}"
            counter += 1
        used_ids.add(candidate)

        title = override.get("title") or old.get("title") or humanize(path.stem)
        subtitle = override.get("subtitle") if "subtitle" in override else old.get("subtitle")

        category = override.get("category") or old.get("category") or DEFAULT_CATEGORY
        if category not in ALLOWED_CATEGORIES:
            category = DEFAULT_CATEGORY

        emoji = override.get("emoji") or old.get("emoji") or DEFAULT_EMOJI

        colors = override.get("colors") or old.get("colors") or PALETTES[int(digest[:2], 16) % len(PALETTES)]
        if not (
            isinstance(colors, list)
            and len(colors) == 2
            and all(isinstance(color, str) and re.fullmatch(r"#[0-9a-fA-F]{6}", color) for color in colors)
        ):
            colors = PALETTES[int(digest[:2], 16) % len(PALETTES)]

        item = {"id": candidate, "title": title}
        if isinstance(subtitle, str) and subtitle.strip():
            item["subtitle"] = subtitle.strip()
        item.update(
            {
                "file": path.name,
                "category": category,
                "emoji": emoji,
                "colors": [color.upper() for color in colors],
                "duration": audio_duration(path),
                "checksum": checksum,
            }
        )
        new_sounds.append(item)

    def comparable(items):
        if not isinstance(items, list):
            return None
        return [
            {key: value for key, value in item.items() if key != "updatedAt"}
            for item in items
            if isinstance(item, dict)
        ]

    changed = comparable(previous_sounds) != new_sounds or not CATALOG_PATH.exists()
    now = datetime.now(timezone.utc).isoformat(timespec="seconds").replace("+00:00", "Z")

    if changed:
        old_version = previous_catalog.get("version", 0) if isinstance(previous_catalog, dict) else 0
        version = int(old_version) + 1 if isinstance(old_version, int) else 1
        updated_at = now
        catalog = {"version": version, "updatedAt": updated_at, "sounds": new_sounds}
        CATALOG_PATH.write_text(
            json.dumps(catalog, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        print(f"catalog.json updated: version {version}, {len(new_sounds)} sounds")
    else:
        print(f"catalog.json is up to date: {len(new_sounds)} sounds")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
