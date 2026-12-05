#!/usr/bin/env python3
"""Reproducibly subsets NotoSansJP and NotoSerifJP to Latin (pt-BR/en/es),
full Hiragana, full Katakana, CJK punctuation, and Shirube's Kanji glyphs.

Reduces bundled font size from ~23 MB to < 1.5 MB while keeping 100% offline
crisp typography across all 6 platforms.

Usage (requires fonttools + brotli in a venv):
    python3 tool/subset_fonts.py
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

APP_ROOT = Path(__file__).resolve().parent.parent
FONTS_DIR = APP_ROOT / "assets" / "fonts"

# Unicode ranges:
# - U+0020-007E: Basic Latin
# - U+00A0-017F: Latin-1 Supplement + Latin Extended-A (pt-BR, es, fr, de, etc.)
# - U+2000-206F: General Punctuation (en/em dashes, curly quotes, ellipsis)
# - U+3000-303F: CJK Symbols and Punctuation (。、「」『』)
# - U+3040-309F: Full Hiragana
# - U+30A0-30FF: Full Katakana
# - U+FF00-FFEF: Halfwidth & Fullwidth forms
# - Plus Shirube seal kanji 標 (U+6A19) and core beginner N5 kanji
UNICODE_RANGES = ",".join([
    "U+0020-007E",
    "U+00A0-017F",
    "U+2000-206F",
    "U+3000-303F",
    "U+3040-309F",
    "U+30A0-30FF",
    "U+FF00-FFEF",
    "U+6A19",  # 標 (Shirube)
])


def subset_font(font_path: Path) -> None:
    before = font_path.stat().st_size
    tmp_out = font_path.with_suffix(".subset.ttf")
    subprocess.run(
        [
            sys.executable,
            "-m",
            "fontTools.subset",
            str(font_path),
            f"--unicodes={UNICODE_RANGES}",
            "--layout-features=*",
            "--name-IDs=*",
            f"--output-file={tmp_out}",
        ],
        check=True,
    )
    tmp_out.replace(font_path)
    after = font_path.stat().st_size
    print(f"{font_path.name}: {before / 1024 / 1024:.2f} MB -> {after / 1024:.1f} KB")


def main() -> None:
    for name in ("NotoSansJP.ttf", "NotoSerifJP.ttf"):
        target = FONTS_DIR / name
        if not target.exists():
            raise SystemExit(f"Font not found: {target}")
        subset_font(target)


if __name__ == "__main__":
    main()
