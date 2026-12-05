<p align="center">
  <img src="docs/site/assets/shirube_logo.png" alt="Shirube Kitsune logo" width="96" />
</p>

<h1 align="center">Shirube (標)</h1>

<p align="center">
  <strong>Calm, 100% offline, open-source Japanese writing &amp; FSRS-5 companion to Anki.</strong><br />
  Built for S Pen, Apple Pencil, Linux, Windows, macOS, and Android.
</p>

<p align="center">
  <a href="https://joelsonsmendonca.github.io/shirube/">Website</a> ·
  <a href="https://github.com/Joelsonsmendonca/shirube/releases/latest">Download Latest Release</a> ·
  <a href="docs/marketing/launch_kit.md">Launch Kit</a> ·
  <a href="LICENSE">GPL-3.0 License</a>
</p>

<p align="center">
  <img src="docs/site/assets/screen_home.png" alt="Shirube Home" width="210" />
  <img src="docs/site/assets/screen_mnemonic.png" alt="Shirube Visual Mnemonic" width="210" />
  <img src="docs/site/assets/screen_tracing.png" alt="Shirube KanjiVG Guided Tracing" width="210" />
</p>

Shirube is designed to **complement Anki — not replace it**. It solves what flashcard decks alone do poorly: vivid visual mnemonics before drawing, guided KanjiVG stroke-order muscle memory, non-punitive freehand recall with FSRS-5, fast confusable-pairs drills (`ぬ/め`, `シ/ツ`, `ソ/ン`), 128 embedded offline Japanese audio files, real mini-words unlocked as soon as you learn each batch, zero-beginner offline grammar, an Android home-screen widget, native **AnkiDroid / AnkiConnect / TSV** export, and **serverless PC ↔ Phone sync over direct Bluetooth RFCOMM (no tethering), USB cable, or LAN Wi-Fi**.

## Core Principles

- **100% Offline Local-First:** Use the full core app in airplane mode with zero account or server required.
- **True Native Everywhere (Zero WebView):** One Flutter (Impeller/Skia) codebase renders native 120 fps calligraphic ink on Android (S Pen `PointerDeviceKind.stylus` + palm rejection), iOS (Apple Pencil), Linux (GTK), Windows (Win32), macOS (Cocoa), and Web (Wasm).
- **Language-Agnostic Core:** Open BCP-47 UI/mnemonic locale registry (ships with `pt-BR`, `en`, and `es` at 100% parity; adding Korean, French, etc. requires only a bundle) and script-agnostic study engine (`language` + `script` metadata).
- **Pedagogy Built on Validated Science:** FSRS-5 spaced repetition, 3–5 character micro-batches, Dual Coding + motor memory, scaffolding-to-free-recall, confusable pairs, dynamic real mini-words unlocked from learned characters, and curated zero-beginner grammar lessons.
- **Companion to Anki:** Built-in FSRS-5 for writing/Kana/grammar drills, plus offline export to **AnkiDroid** (Android native Kotlin bridge), **AnkiConnect** (Desktop), and `.apkg`.
- **Serverless Auto-Update:** Signed GitHub Releases in-app updates (SHA-256 verified) on Android & Desktop, PWA Service Worker on Web, and optional Shorebird Dart OTA later.
- **Optional Sync & Opt-In AI:** Optional lightweight **Go** backend (`docker compose up`) for multi-device sync; optional BYOK AI Tutor in-app (keys stored only in OS secure storage) and planned local `shirube-mcp` server for desktop AI agents.

## Monorepo Layout

```text
src/
├── core/               # Pure Dart domain (FSRS-5, KanjiVG 0..109, stroke math, catalogs, grammar, sync, i18n)
├── app/                # Unified native Flutter client (Android, iOS, Linux, Windows, macOS, Web)
└── backend/            # Optional Go REST/JSON API (chi + Huma + sqlc + pgx/v5 + goose + PostgreSQL)
```

See [docs/architecture.md](docs/architecture.md), [docs/decisions/0001-initial-architecture.md](docs/decisions/0001-initial-architecture.md), and [docs/decisions/0002-flutter-dart-go-and-agnostic-core.md](docs/decisions/0002-flutter-dart-go-and-agnostic-core.md) for architectural details.

## Contributing

Contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) and [AGENTS.md](AGENTS.md) before opening a pull request. All PRs target `dev`.

## License & Data Attribution

- Source code is licensed under the **GNU General Public License v3.0** — see [LICENSE](LICENSE).
- Open-source linguistic and stroke-order datasets (`KanjiVG`, `JMdict`, `KANJIDIC2`) are credited with their respective Creative Commons licenses in [CREDITS.md](CREDITS.md).
