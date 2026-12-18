#!/usr/bin/env python3
"""Packs the spoken clips into a shared library of AAC files.

Every clip is named by the text it speaks, so two keys that speak the same
sentence point at one file. Each file is AAC 32 kbps mono 24 kHz with the
leading silence cut to 50 ms (the speech itself is untouched).

Input:  build/audio_src/<key>.mp3, from tool/generate_kana_audio.py
Output: assets/audio/library/<hash>.m4a and assets/audio/manifest.json

Usage (from src/app):
    python3 tool/build_audio_library.py
"""
from __future__ import annotations

import hashlib
import json
import subprocess
import sys
from pathlib import Path

from audio_items import RATE, VOICE, catalog_items, dictionary_items, kana_items, lesson_items

SOURCE = Path("build/audio_src")
LIBRARY = Path("assets/audio/library")
MANIFEST = Path("assets/audio/manifest.json")
BITRATE = "32k"
LEADING_PAD_SECONDS = 0.05
SCHEMA_VERSION = 1


def clip_name(text: str) -> str:
    digest = hashlib.sha256(f"{VOICE}|{RATE}|{text}".encode("utf-8")).hexdigest()
    return digest[:16]


def collect() -> dict[str, str]:
    items: dict[str, str] = {}
    for key, text in kana_items() + catalog_items() + lesson_items() + dictionary_items():
        if items.setdefault(key, text) != text:
            sys.exit(f"conflicting text for key {key}")
    return items


def encode(source: Path, target: Path) -> None:
    cmd = [
        "ffmpeg", "-v", "error", "-y", "-i", str(source),
        "-af", (
            "silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0,"
            f"adelay={int(LEADING_PAD_SECONDS * 1000)}:all=1"
        ),
        "-ac", "1", "-ar", "24000", "-c:a", "aac", "-b:a", BITRATE,
        "-movflags", "+faststart", str(target),
    ]
    subprocess.run(cmd, check=True)


def duration(path: Path) -> float:
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration",
         "-of", "csv=p=0", str(path)],
        check=True, capture_output=True, text=True,
    ).stdout.strip()
    return float(out)


def main() -> None:
    items = collect()
    missing = [key for key in items if not (SOURCE / f"{key}.mp3").is_file()]
    if missing:
        sys.exit(f"{len(missing)} clips have no source, e.g. {missing[:3]}")

    LIBRARY.mkdir(parents=True, exist_ok=True)
    clips: dict[str, str] = {}
    encoded: dict[str, str] = {}
    for key in sorted(items):
        text = items[key]
        name = clip_name(text)
        rel = f"library/{name}.m4a"
        clips[key] = rel
        if name in encoded:
            continue
        encoded[name] = key
        target = LIBRARY / f"{name}.m4a"
        if not target.is_file():
            encode(SOURCE / f"{key}.mp3", target)
        if duration(target) <= 0:
            sys.exit(f"empty output for {key}")

    used = {Path(p).name for p in clips.values()}
    for stale in LIBRARY.glob("*.m4a"):
        if stale.name not in used:
            stale.unlink()

    MANIFEST.write_text(
        json.dumps(
            {"schemaVersion": SCHEMA_VERSION, "format": "m4a", "clips": dict(sorted(clips.items()))},
            ensure_ascii=False, indent=2,
        ) + "\n",
        encoding="utf-8",
    )
    total = sum((LIBRARY / n).stat().st_size for n in used)
    print(f"keys={len(clips)} files={len(used)} library={total / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
