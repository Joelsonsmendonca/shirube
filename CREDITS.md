# Credits & Third-Party Attribution

Shirube builds on the remarkable work of the open-source Japanese linguistic and developer community.

## Datasets

### KanjiVG
- **Source:** [KanjiVG](https://kanjivg.tagaini.net/) ([GitHub](https://github.com/KanjiVG/kanjivg))
- **Author:** Ulrich Apel and contributors
- **License:** [Creative Commons Attribution-ShareAlike 3.0 (CC BY-SA 3.0)](https://creativecommons.org/licenses/by-sa/3.0/)
- **Usage:** Stroke order, stroke direction, and SVG vector paths (`0..109` viewBox) for Hiragana, Katakana, and Kanji. The embedded Kana, first-grade Kanji and JLPT N5 Kanji stroke SVGs in `src/core/assets/kanjivg/` (Kanji from release `r20260714`) are KanjiVG files and remain subject to CC BY-SA 3.0.

### Tanos JLPT N5 lists
- **Source:** [Tanos JLPT resources](http://www.tanos.co.uk/jlpt/), via the copy in `tools/ref/n5.json` of [asfiowilma/jelly-jlpt](https://github.com/asfiowilma/jelly-jlpt) (MIT)
- **Author:** Jonathan Waller
- **License:** [Creative Commons Attribution (CC BY)](https://creativecommons.org/licenses/by/4.0/)
- **Usage:** The N5 grammar points, kanji and vocabulary in `src/core/tool/jlpt/tanos_n5.json`, used to measure what the app teaches. Only the list of items is used; every lesson, sentence and translation in the app is written for Shirube.

### KANJIDIC2 & Curated Reading Dictionary
- **Source:** [Electronic Dictionary Research and Development Group (EDRDG)](https://www.edrdg.org/)
- **License:** [Creative Commons Attribution-ShareAlike 4.0 (CC BY-SA 4.0)](https://creativecommons.org/licenses/by-sa/4.0/)
- **Usage:** Every on and kun reading and stroke count of the 80 first-grade Kanji and the 30 JLPT N5 Kanji in `src/core/assets/catalog/kanji/` was checked against KANJIDIC2. Graded vocabulary (`src/core/assets/catalog/words/`, `reading/vocab.json`) and the reading reference dictionary (`reading/dictionary.json`, including extra story Kanji radicals, component parts, and example sentences) are curated original entries maintained in this repository (not a bulk `JMdict` import).

### Typography & Offline Audio
- **Noto Sans JP & Noto Serif JP:** Google Fonts, licensed under the [SIL Open Font License 1.1 (OFL-1.1)](https://scripts.sil.org/OFL), bundled offline in `src/app/assets/fonts/`.
- **Offline Kana, Mini-Word & Kanji Pronunciation Audio:** Reproducibly generated via `src/app/tool/generate_kana_audio.py` (`ja-JP-NanamiNeural`), packed by `src/app/tool/build_audio_library.py`, and bundled offline in `src/app/assets/audio/`.

## Algorithms, Frameworks & Open-Source Ecosystems

- **[FSRS (Free Spaced Repetition Scheduler)](https://github.com/open-spaced-repetition/fsrs4anki):** Open-source spaced repetition algorithm (DSR model, FSRS-5) created by Jarrett Ye and the Open Spaced Repetition community.
- **[Flutter & Dart](https://flutter.dev/):** Cross-platform native GPU UI framework and language powering Android, iOS, Linux, Windows, macOS, and Web.
- **[AnkiDroid API](https://github.com/ankidroid/Anki-Android):** Official Android ContentProvider API (`AddContentApi`) for offline Anki integration.
- **[Go](https://go.dev/), [chi](https://github.com/go-chi/chi), [Huma](https://huma.rocks/), [sqlc](https://sqlc.dev/), [pgx](https://github.com/jackc/pgx):** Open-source backend ecosystem powering Shirube's optional self-hostable sync server.

## Level 2 readings

Original graded retellings of traditional Japanese tales. Plot references accessed December 12, 2026. No source illustrations or recordings are bundled.

- Kids Web Japan — [Momotaro](https://web-japan.org/kidsweb/folk/momotaro/momotaro01.html), [Nezumi no Yomeiri](https://web-japan.org/kidsweb/folk/yomeiri/yomeiri01.html), [Kasajizo](https://web-japan.org/kidsweb/folk/kasajizo/kasajizo01.html) and [Urashima Taro](https://web-japan.org/kidsweb/folk/urashimataro/urashimataro01.html).
- Japan Foundation, Sydney — [Omusubi Kororin](https://classroomresources.sydney.jpf.go.jp/resources/play-omusubi-kororin/).
- CiNii — [Ninjin to Gobō to Daikon](https://cir.nii.ac.jp/crid/1130000796265944960) (catalogued as a Japanese folktale).
- Wikipedia (ja) — [Furuya no Mori](https://ja.wikipedia.org/wiki/%E3%81%B5%E3%82%8B%E3%82%84%E3%81%AE%E3%82%82%E3%82%8A).
- Ehon Navi — [Daiku to Oniroku](https://www.ehonnavi.net/ehon00.asp?no=990).

The ten original sumi-e scene illustrations were generated with OpenAI ImageGen and released under CC0 1.0. See the [artwork provenance and prompts](src/app/assets/images/stories/ART.md).

Story pronunciation uses the same NanamiNeural voice via edge-tts.
