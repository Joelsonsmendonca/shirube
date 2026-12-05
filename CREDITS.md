# Credits & Third-Party Attribution

Shirube builds on the remarkable work of the open-source Japanese linguistic and developer community.

## Datasets

### KanjiVG
- **Source:** [KanjiVG](https://kanjivg.tagaini.net/) ([GitHub](https://github.com/KanjiVG/kanjivg))
- **Author:** Ulrich Apel and contributors
- **License:** [Creative Commons Attribution-ShareAlike 3.0 (CC BY-SA 3.0)](https://creativecommons.org/licenses/by-sa/3.0/)
- **Usage:** Stroke order, stroke direction, and SVG vector paths (`0..109` viewBox) for Hiragana, Katakana, and Kanji. The embedded Kana and first-grade Kanji stroke SVGs in `src/core/assets/kanjivg/` (Kanji from release `r20260714`) are KanjiVG files and remain subject to CC BY-SA 3.0.

### JMdict & KANJIDIC2
- **Source:** [Electronic Dictionary Research and Development Group (EDRDG)](https://www.edrdg.org/)
- **License:** [Creative Commons Attribution-ShareAlike 4.0 (CC BY-SA 4.0)](https://creativecommons.org/licenses/by-sa/4.0/)
- **Usage:** Offline Japanese vocabulary dictionary, readings, meanings, and Kanji metadata. Every on and kun reading of the 80 first-grade Kanji in `src/core/assets/catalog/kanji/` was checked against KANJIDIC2, and their stroke counts match it.

### Typography & Offline Audio
- **Noto Sans JP & Noto Serif JP:** Google Fonts, licensed under the [SIL Open Font License 1.1 (OFL-1.1)](https://scripts.sil.org/OFL), bundled offline in `src/app/assets/fonts/`.
- **Offline Kana, Mini-Word & Kanji Pronunciation Audio:** Reproducibly generated via `src/app/tool/generate_kana_audio.py` (`ja-JP-NanamiNeural`) and bundled offline in `src/app/assets/audio/`.

## Algorithms, Frameworks & Open-Source Ecosystems

- **[FSRS (Free Spaced Repetition Scheduler)](https://github.com/open-spaced-repetition/fsrs4anki):** Open-source spaced repetition algorithm (DSR model, FSRS-5) created by Jarrett Ye and the Open Spaced Repetition community.
- **[Flutter & Dart](https://flutter.dev/):** Cross-platform native GPU UI framework and language powering Android, iOS, Linux, Windows, macOS, and Web.
- **[AnkiDroid API](https://github.com/ankidroid/Anki-Android):** Official Android ContentProvider API (`AddContentApi`) for offline Anki integration.
- **[Go](https://go.dev/), [chi](https://github.com/go-chi/chi), [Huma](https://huma.rocks/), [sqlc](https://sqlc.dev/), [pgx](https://github.com/jackc/pgx):** Open-source backend ecosystem powering Shirube's optional self-hostable sync server.
