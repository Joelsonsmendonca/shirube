#!/usr/bin/env python3
"""Reproducible offline Kana, mini-word, kanji and lesson sentence audio generator (ja-JP-NanamiNeural).

Words, kanji and lesson sentences are read from the study catalog JSON, so
content added there only needs this script run again.

Usage:
    python3 tool/generate_kana_audio.py [--force]
    python3 tool/generate_kana_audio.py --kana-only
"""
from __future__ import annotations

import asyncio
import json
import re
import sys
from pathlib import Path

import edge_tts

VOICE = "ja-JP-NanamiNeural"
RATE = "-10%"

# Kana readings (basic, Dakuten/Handakuten, Yoon)
KANA_ITEMS: list[tuple[str, str]] = [
    ("kana_a", "あ"), ("kana_i", "い、"), ("kana_u", "う"), ("kana_e", "え"), ("kana_o", "お"),
    ("kana_ka", "か"), ("kana_ki", "き"), ("kana_ku", "く"), ("kana_ke", "け"), ("kana_ko", "こ"),
    ("kana_sa", "さ"), ("kana_shi", "し"), ("kana_su", "す"), ("kana_se", "せ"), ("kana_so", "そ"),
    ("kana_ta", "た"), ("kana_chi", "ち"), ("kana_tsu", "つ"), ("kana_te", "て"), ("kana_to", "と"),
    ("kana_na", "な"), ("kana_ni", "に"), ("kana_nu", "ぬ、"), ("kana_ne", "ね"), ("kana_no", "の"),
    ("kana_ha", "は"), ("kana_hi", "ひ"), ("kana_fu", "ふ"), ("kana_he", "へ"), ("kana_ho", "ほ"),
    ("kana_ma", "ま"), ("kana_mi", "み"), ("kana_mu", "む"), ("kana_me", "め"), ("kana_mo", "も"),
    ("kana_ya", "や"), ("kana_yu", "ゆ"), ("kana_yo", "よ"),
    ("kana_ra", "ら"), ("kana_ri", "り"), ("kana_ru", "る"), ("kana_re", "れ"), ("kana_ro", "ろ"),
    ("kana_wa", "わ"), ("kana_wo", "を"), ("kana_n", "ん"),
    # 23 unique Dakuten & Handakuten readings (with trailing pause to avoid word misreads)
    ("kana_ga", "が、"), ("kana_gi", "ぎ、"), ("kana_gu", "ぐ、"), ("kana_ge", "げ、"), ("kana_go", "ご、"),
    ("kana_za", "ざ、"), ("kana_ji", "じ、"), ("kana_zu", "ず、"), ("kana_ze", "ぜ、"), ("kana_zo", "ぞ、"),
    ("kana_da", "だ、"), ("kana_de", "で、"), ("kana_do", "ど、"),
    ("kana_ba", "ば、"), ("kana_bi", "び、"), ("kana_bu", "ぶ、"), ("kana_be", "べ、"), ("kana_bo", "ぼ、"),
    ("kana_pa", "ぱ、"), ("kana_pi", "ぴ、"), ("kana_pu", "ぷ、"), ("kana_pe", "ぺ、"), ("kana_po", "ぽ、"),
    # 33 unique Yoon (combo) readings
    ("kana_kya", "きゃ、"), ("kana_kyu", "きゅ、"), ("kana_kyo", "きょ、"),
    ("kana_sha", "しゃ、"), ("kana_shu", "しゅ、"), ("kana_sho", "しょ、"),
    ("kana_cha", "ちゃ、"), ("kana_chu", "ちゅ、"), ("kana_cho", "ちょ、"),
    ("kana_nya", "にゃ、"), ("kana_nyu", "にゅ、"), ("kana_nyo", "にょ、"),
    ("kana_hya", "ひゃ、"), ("kana_hyu", "ひゅ、"), ("kana_hyo", "ひょ、"),
    ("kana_mya", "みゃ、"), ("kana_myu", "みゅ、"), ("kana_myo", "みょ、"),
    ("kana_rya", "りゃ、"), ("kana_ryu", "りゅ、"), ("kana_ryo", "りょ、"),
    ("kana_gya", "ぎゃ、"), ("kana_gyu", "ぎゅ、"), ("kana_gyo", "ぎょ、"),
    ("kana_ja", "じゃ、"), ("kana_ju", "じゅ、"), ("kana_jo", "じょ、"),
    ("kana_bya", "びゃ、"), ("kana_byu", "びゅ、"), ("kana_byo", "びょ、"),
    ("kana_pya", "ぴゃ、"), ("kana_pyu", "ぴゅ、"), ("kana_pyo", "ぴょ、"),
]


CATALOG = Path("../core/assets/catalog")


def spoken(text: str) -> str:
    # The voice skips or clips a lone kana; a trailing comma makes it say it.
    return text + "、" if len(text) == 1 else text


def kana_items() -> list[tuple[str, str]]:
    return [(key, spoken(text)) for key, text in KANA_ITEMS]


def catalog_items() -> list[tuple[str, str]]:
    index = json.loads((CATALOG / "index.json").read_text(encoding="utf-8"))
    items: list[tuple[str, str]] = []
    for path in index["words"]:
        for word in json.loads((CATALOG / path).read_text(encoding="utf-8"))["words"]:
            items.append((f"word_{word['id'].split(':')[-1]}", spoken(word["text"])))
    known = {key for key, _ in items}
    vocab = json.loads((CATALOG / index["readingVocab"]).read_text(encoding="utf-8"))
    for entry in vocab["entries"]:
        key = "word_" + entry.get("audio", entry["id"].split(":")[-1])
        if entry["kind"] == "word" and key not in known:
            items.append((key, spoken(entry["kana"])))
    for path in index["kanji"]:
        for kanji in json.loads((CATALOG / path).read_text(encoding="utf-8"))["kanji"]:
            items.append((f"kanji_{ord(kanji['symbol']):x}", spoken(kanji["reading"])))
    return items


def sentence_text(sentence: str) -> str:
    # Spaces only help the learner see word boundaries; the voice would pause
    # on each one. The wide space separates a pair of words, so it stays a
    # short pause.
    return sentence.replace(" ", "").replace("\u3000", "、")


def lesson_items() -> list[tuple[str, str]]:
    index = json.loads((CATALOG / "index.json").read_text(encoding="utf-8"))
    items: dict[str, str] = {}
    for path in index["reading"]:
        story = json.loads((CATALOG / path).read_text(encoding="utf-8"))["reading"]
        for scene in story["scenes"]:
            for line in scene["lines"]:
                text = re.sub(r"{[^{}:]+:([^{}]+)}", r"\1", line["text"])
                items[line["audio"]] = sentence_text(text)
    for path in index["grammar"] + index["writing"]:
        lesson = json.loads((CATALOG / path).read_text(encoding="utf-8"))["lesson"]
        for example in lesson["examples"]:
            items[example["audio"]] = sentence_text(example["sentence"])
        for exercise in lesson["exercises"]:
            audio = exercise.get("audio")
            if audio is None or audio in items:
                continue
            # A listening question with no example behind it speaks its answer.
            spoken_text = exercise.get("sentence") if exercise["type"] == "meaning" else exercise["answer"]
            items[audio] = sentence_text(spoken_text)
    for path in index["words"]:
        for word in json.loads((CATALOG / path).read_text(encoding="utf-8"))["words"]:
            example = word.get("example")
            if example is not None:
                items[example["audio"]] = sentence_text(example["sentence"])
    return [(f"sentence_{audio}", text) for audio, text in items.items()]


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
    out_dir = Path("assets/audio")
    out_dir.mkdir(parents=True, exist_ok=True)
    sem = asyncio.Semaphore(2 if kana_only else 6)
    items = (
        kana_items()
        if kana_only
        else kana_items() + catalog_items() + lesson_items()
    )
    results = await asyncio.gather(
        *(generate_one(out_dir, k, t, force, sem) for k, t in items)
    )
    gen = sum(1 for r in results if r == "generated")
    skp = sum(1 for r in results if r == "skipped")
    print(f"Audio sync complete: {gen} generated, {skp} existing, total={len(items)}")


if __name__ == "__main__":
    asyncio.run(main())
