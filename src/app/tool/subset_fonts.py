#!/usr/bin/env python3
"""Reproducibly subsets Noto Sans CJK JP and Noto Serif CJK JP to Latin
(pt-BR/en/es), full Hiragana, full Katakana, CJK punctuation, and every Kanji
glyph referenced anywhere in Shirube's study catalog (words, grammar, writing,
readings, reading vocab, and kanji).

Usage:
    python3 tool/subset_fonts.py
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

APP_ROOT = Path(__file__).resolve().parent.parent
REPO_ROOT = APP_ROOT.parent.parent
CATALOG_DIR = REPO_ROOT / "src" / "core" / "assets" / "catalog"
FONTS_DIR = APP_ROOT / "assets" / "fonts"

SYSTEM_SOURCES = {
    "NotoSansJP.ttf": Path("/usr/share/fonts/noto-cjk/NotoSansCJK-Regular.ttc"),
    "NotoSerifJP.ttf": Path("/usr/share/fonts/noto-cjk/NotoSerifCJK-Regular.ttc"),
}

BASE_RANGES = [
    "U+0020-007E",
    "U+00A0-017F",
    "U+2000-206F",
    "U+3000-303F",
    "U+3040-309F",
    "U+30A0-30FF",
    "U+FF00-FFEF",
    "U+6A19",  # 標 (Shirube)
]


def collect_catalog_codepoints() -> list[str]:
    codepoints: set[int] = set()
    for path in sorted(CATALOG_DIR.rglob("*.json")):
        text = path.read_text(encoding="utf-8")
        for ch in text:
            cp = ord(ch)
            if (
                0x3400 <= cp <= 0x4DBF
                or 0x4E00 <= cp <= 0x9FFF
                or cp in (0x3005, 0x30F6)
            ):
                codepoints.add(cp)
    return [f"U+{cp:04X}" for cp in sorted(codepoints)]


def subset_font(source: Path, dest: Path, unicodes: str) -> None:
    tmp_out = dest.with_suffix(".subset.tmp")
    cmd = [
        sys.executable,
        "-m",
        "fontTools.subset",
        str(source),
        f"--unicodes={unicodes}",
        "--layout-features=*",
        "--name-IDs=*",
        f"--output-file={tmp_out}",
    ]
    if source.suffix == ".ttc":
        # Index 0 in Noto*CJK-Regular.ttc is the Japanese (JP) face.
        cmd.append("--font-number=0")
    subprocess.run(cmd, check=True)
    tmp_out.replace(dest)
    after = dest.stat().st_size
    print(f"{dest.name}: {after / 1024:.1f} KB")


def main() -> None:
    extra = collect_catalog_codepoints()
    unicodes = ",".join(BASE_RANGES + extra)
    print(f"Catalog kanji/extra codepoints included: {len(extra)}")
    for name, system_src in SYSTEM_SOURCES.items():
        dest = FONTS_DIR / name
        src = system_src if system_src.exists() else dest
        if not src.exists():
            raise SystemExit(f"Font source not found: {src}")
        subset_font(src, dest, unicodes)


if __name__ == "__main__":
    main()
