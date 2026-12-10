#!/usr/bin/env python3
"""Generate Google Play whatsnew-<locale> files (<=500 chars) from docs/release-notes/<ver>.json."""
from __future__ import annotations

import json
import sys
from pathlib import Path

PLAY_MAX_CHARS = 500
LOCALE_MAP = (
    ("pt-BR", "pt-BR"),
    ("en-US", "en"),
    ("es-ES", "es"),
)


def _trim_to_limit(text: str, limit: int = PLAY_MAX_CHARS) -> str:
    if len(text) <= limit:
        return text
    cut = text[: limit - 1].rstrip()
    last_space = cut.rfind(" ")
    if last_space > limit // 2:
        cut = cut[:last_space].rstrip(" ,;:-")
    return f"{cut}…"


def format_notes(lines: list[str], limit: int = PLAY_MAX_CHARS) -> str:
    cleaned = [line.strip() for line in lines if isinstance(line, str) and line.strip()]
    if not cleaned:
        return ""
    bullets: list[str] = []
    for line in cleaned:
        candidate = f"• {line}"
        joined = "\n".join([*bullets, candidate])
        if len(joined) <= limit:
            bullets.append(candidate)
            continue
        if not bullets:
            return _trim_to_limit(candidate, limit)
        remaining = limit - len("\n".join(bullets)) - 1
        if remaining >= 40:
            bullets.append(_trim_to_limit(candidate, remaining))
        break
    return "\n".join(bullets)


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        sys.stderr.write("Usage: build_play_whatsnew.py <notes.json> <output_dir>\n")
        return 2

    notes_path = Path(argv[1])
    out_dir = Path(argv[2])
    payload = json.loads(notes_path.read_text(encoding="utf-8"))
    notes = payload.get("notes")
    if not isinstance(notes, dict):
        sys.stderr.write(f"Invalid release notes JSON (missing 'notes' object): {notes_path}\n")
        return 1

    out_dir.mkdir(parents=True, exist_ok=True)
    fallback = notes.get("en") if isinstance(notes.get("en"), list) else []

    for play_locale, source_key in LOCALE_MAP:
        raw_lines = notes.get(source_key)
        lines = raw_lines if isinstance(raw_lines, list) and raw_lines else fallback
        formatted = format_notes(lines)
        if not formatted:
            sys.stderr.write(f"Empty release notes for {play_locale} in {notes_path}\n")
            return 1
        (out_dir / f"whatsnew-{play_locale}").write_text(f"{formatted}\n", encoding="utf-8")

    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
