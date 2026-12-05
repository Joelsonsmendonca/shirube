#!/usr/bin/env python3
"""Reproducible offline Kana & mini-word Japanese audio generator (ja-JP-NanamiNeural).

Usage:
    python3 tool/generate_kana_audio.py [--force]
"""
from __future__ import annotations

import asyncio
import sys
from pathlib import Path

import edge_tts

VOICE = "ja-JP-NanamiNeural"
RATE = "-10%"

# 46 basic Kana readings (shared by Hiragana and Katakana) + 26 MVP mini-words
AUDIO_ITEMS: list[tuple[str, str]] = [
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
    # MVP real mini-words
    ("word_ai", "あい"), ("word_ue", "うえ"), ("word_ao", "あお"), ("word_ie", "いえ"),
    ("word_aka", "あか"), ("word_ike", "いけ"), ("word_eki", "えき"), ("word_kao", "かお"),
    ("word_sushi", "すし"), ("word_ushi", "うし"), ("word_asa", "あさ"), ("word_kasa", "かさ"),
    ("word_tako", "たこ"), ("word_tsuki", "つき"), ("word_neko", "ねこ"), ("word_inu", "いぬ"),
    ("word_hana", "はな"), ("word_hoshi", "ほし"), ("word_yama", "やま"), ("word_yuki", "ゆき"),
    ("word_sora", "そら"), ("word_sakura", "さくら"), ("word_nihon", "にほん"),
    ("word_aisu", "アイス"), ("word_kamera", "カメラ"), ("word_anime", "アニメ"),
]


async def generate_one(out_dir: Path, key: str, text: str, force: bool, sem: asyncio.Semaphore) -> str:
    target = out_dir / f"{key}.mp3"
    if not force and target.exists() and target.stat().st_size > 0:
        return "skipped"
    async with sem:
        communicate = edge_tts.Communicate(text, VOICE, rate=RATE)
        await communicate.save(str(target))
        return "generated"


async def main() -> None:
    force = "--force" in sys.argv
    out_dir = Path("assets/audio")
    out_dir.mkdir(parents=True, exist_ok=True)
    sem = asyncio.Semaphore(6)
    results = await asyncio.gather(
        *(generate_one(out_dir, k, t, force, sem) for k, t in AUDIO_ITEMS)
    )
    gen = sum(1 for r in results if r == "generated")
    skp = sum(1 for r in results if r == "skipped")
    print(f"Audio sync complete: {gen} generated, {skp} existing, total={len(AUDIO_ITEMS)}")


if __name__ == "__main__":
    asyncio.run(main())
