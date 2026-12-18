#!/usr/bin/env python3
"""Speaks every audio clip with ja-JP-NanamiNeural into build/audio_src.

The clips are then packed into the app library by tool/build_audio_library.py.
Words, kanji and lesson sentences are read from the study catalog JSON, so
content added there only needs both scripts run again.

Usage:
    python3 tool/generate_kana_audio.py [--force]
    python3 tool/generate_kana_audio.py --kana-only
"""
from __future__ import annotations

import asyncio
import sys
from pathlib import Path

import edge_tts

from audio_items import RATE, VOICE, catalog_items, dictionary_items, kana_items, lesson_items

async def generate_one(out_dir: Path, key: str, text: str, force: bool, sem: asyncio.Semaphore) -> str:
    target = out_dir / f"{key}.mp3"
    if not force and target.exists() and target.stat().st_size > 0:
        return "skipped"
    async with sem:
        communicate = edge_tts.Communicate(text, VOICE, rate=RATE)
        temporary = target.with_suffix(".mp3.part")
        try:
            await asyncio.wait_for(communicate.save(str(temporary)), timeout=45)
            temporary.replace(target)
        finally:
            temporary.unlink(missing_ok=True)
        return "generated"


async def main() -> None:
    kana_only = "--kana-only" in sys.argv
    force = "--force" in sys.argv or kana_only
    out_dir = Path("build/audio_src")
    out_dir.mkdir(parents=True, exist_ok=True)
    sem = asyncio.Semaphore(2 if kana_only else 6)
    items = (
        kana_items()
        if kana_only
        else kana_items() + catalog_items() + lesson_items() + dictionary_items()
    )
    results = await asyncio.gather(
        *(generate_one(out_dir, k, t, force, sem) for k, t in items)
    )
    gen = sum(1 for r in results if r == "generated")
    skp = sum(1 for r in results if r == "skipped")
    print(f"Audio sync complete: {gen} generated, {skp} existing, total={len(items)}")


if __name__ == "__main__":
    asyncio.run(main())
