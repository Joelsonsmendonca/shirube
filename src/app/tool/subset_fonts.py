#!/usr/bin/env python3
"""Reproducibly subsets NotoSansJP and NotoSerifJP to Latin (pt-BR/en/es),
full Hiragana, full Katakana, CJK punctuation, and every kanji the app shows.

Reduces bundled font size from ~23 MB to < 1.5 MB while keeping 100% offline
crisp typography across all 6 platforms. A subset cannot gain glyphs back, so
it always starts from the original variable fonts (Google Fonts, OFL-1.1):
ofl/notosansjp/NotoSansJP[wght].ttf and ofl/notoserifjp/NotoSerifJP[wght].ttf,
saved as NotoSansJP.ttf and NotoSerifJP.ttf in one folder.

Usage, from src/app:
    uv run --with fonttools python tool/subset_fonts.py <folder with the originals>
"""
from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

APP_ROOT = Path(__file__).resolve().parent.parent
FONTS_DIR = APP_ROOT / "assets" / "fonts"
CORE = APP_ROOT.parent / "core"
# Every kanji in the catalog (kanji, words, lessons, readings) and in the UI
# strings; test/font_coverage_test.dart fails when one is left out.
TEXT_SOURCES = [
    *sorted((CORE / "assets" / "catalog").rglob("*.json")),
    *sorted((CORE / "lib" / "src" / "i18n" / "bundles").glob("*.dart")),
]
KANJI = re.compile(r"[\u3400-\u4DBF\u4E00-\u9FFF]")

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


def app_kanji() -> str:
    found = {ch for path in TEXT_SOURCES for ch in KANJI.findall(path.read_text(encoding="utf-8"))}
    return ",".join(f"U+{ord(ch):04X}" for ch in sorted(found))


def subset_font(source: Path, target: Path, unicodes: str) -> None:
    subprocess.run(
        [
            sys.executable,
            "-m",
            "fontTools.subset",
            str(source),
            f"--unicodes={unicodes}",
            "--layout-features=*",
            "--name-IDs=*",
            f"--output-file={target}",
        ],
        check=True,
    )
    print(f"{target.name}: {source.stat().st_size / 1024 / 1024:.2f} MB -> {target.stat().st_size / 1024:.1f} KB")


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    originals = Path(sys.argv[1])
    unicodes = f"{UNICODE_RANGES},{app_kanji()}"
    for name in ("NotoSansJP.ttf", "NotoSerifJP.ttf"):
        source = originals / name
        if not source.exists():
            raise SystemExit(f"Font not found: {source}")
        subset_font(source, FONTS_DIR / name, unicodes)


if __name__ == "__main__":
    main()
