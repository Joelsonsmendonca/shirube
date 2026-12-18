<p align="center">
  <img src="docs/site/assets/shirube_logo.png" alt="Shirube Kitsune logo" width="96" />
</p>

<h1 align="center">Shirube (標)</h1>

<p align="center">
  <strong>Calm, 100% offline, open-source Japanese writing, lessons &amp; FSRS-5 companion to Anki.</strong><br />
  Native on Android, Linux, Windows, macOS, and iOS — works with finger, stylus, or mouse.
</p>

<p align="center">
  <a href="https://joelsonsmendonca.github.io/shirube/">Website</a> ·
  <a href="https://github.com/Joelsonsmendonca/shirube/releases/latest">Download Latest Release</a> ·
  <a href="https://www.reddit.com/r/shirube">Community (r/shirube)</a> ·
  <a href="https://github.com/sponsors/Joelsonsmendonca">Sponsor</a> ·
  <a href="LICENSE">GPL-3.0 License</a>
</p>

<p align="center">
  <img src="docs/site/assets/en/screen_home.png" alt="Shirube Home" width="210" />
  <img src="docs/site/assets/en/screen_lesson.png" alt="Shirube Interactive Lesson" width="210" />
  <img src="docs/site/assets/en/screen_tracing.png" alt="Shirube KanjiVG Guided Tracing" width="210" />
</p>

Shirube is designed to **complement Anki — not replace it**. It gives zero-beginners and self-learners a quiet, structured daily path that works completely in airplane mode:

- **92 Hiragana & Katakana (including dakuten, handakuten, and small ゃ/ゅ/ょ):** visual mnemonics, offline pronunciation audio, real **KanjiVG** stroke-order guides, and gentle freehand recall without punishment.
- **6 writing lessons & 45 interactive grammar lessons:** short explanation screens you can step back through or revisit mid-exercise, example sentences with offline audio and tap-a-word glosses, and choose / understand / sentence-building exercises.
- **760 everyday words & 110 Kanji, covering the whole JLPT N5 list (Tanos):** unlocked as you learn the characters, each with example sentences, readings, offline audio, and guided stroke writing.
- **Stage-closing short readings:** read a short Japanese passage with audio and 3 comprehension questions at the end of each stage.
- **FSRS-5 spaced repetition & confusable-pairs drills:** daily reviews scheduled on your local civil date, 2-minute drills for lookalikes (`ぬ/め`, `シ/ツ`, `ソ/ン`), and a native Android home-screen widget.
- **First-class Anki companion:** 1-tap idempotent export to **AnkiDroid** (Android), **AnkiConnect** (Desktop), or `.tsv` — zero duplicate notes.
- **Serverless PC ↔ Phone sync:** merge study progress directly over **Bluetooth RFCOMM** (no tethering), **USB cable**, or **local Wi-Fi** protected by an ephemeral 6-digit PIN. No cloud account required.
- **Desktop local MCP server (read-only):** let Claude, Codex, or Antigravity inspect your local progress and build a study session tailored to what you actually know.

## Install

- **Android (Google Play):** [Shirube on Google Play](https://play.google.com/store/apps/details?id=org.shirube.shirube_app), currently in closed testing, so the page opens only for enrolled testers.
- **Android (ARM64 APK):** Download the latest `.apk` from [GitHub Releases](https://github.com/Joelsonsmendonca/shirube/releases/latest) or import this GitHub repository into [Obtainium](https://obtainium.imranr.dev/) to track APK updates.
- **Linux (x64):** `.deb` package or portable `.tar.gz` from [GitHub Releases](https://github.com/Joelsonsmendonca/shirube/releases/latest). The portable build plays its AAC audio through GStreamer, so it needs the good plugins and an AAC decoder (`gst-libav` or the bad plugins), which the `.deb` installs for you.
- **Windows (x64):** `.exe` installer from [GitHub Releases](https://github.com/Joelsonsmendonca/shirube/releases/latest).
- **macOS:** Universal `.dmg` from [GitHub Releases](https://github.com/Joelsonsmendonca/shirube/releases/latest).
- **Google Play build:** the Play release is built by `flutter build appbundle --release --flavor play --dart-define=DISABLE_SELF_UPDATE=true`, which omits Play-restricted permissions (`REQUEST_INSTALL_PACKAGES`, `SCHEDULE_EXACT_ALARM`) and disables the built-in GitHub Releases update checker. Direct GitHub builds use `--flavor direct`.

## Core Principles

- **100% Offline Local-First:** Every lesson, KanjiVG stroke file, word, audio clip, and FSRS-5 review works in airplane mode with zero account or server required.
- **True Native Everywhere:** One Flutter codebase renders crisp native ink on Android, Linux (GTK), Windows (Win32), macOS (Cocoa), and iOS — with automatic palm rejection whenever a stylus is used and effortless finger/mouse support otherwise.
- **Open Multilingual Core:** Ships with `en`, `pt-BR`, and `es` at 100% key and placeholder parity via an open BCP-47 registry.
- **Privacy by Architecture:** Zero ads, zero analytics, zero tracking. Optional BYOK AI Tutor keys stay exclusively in OS secure storage.

## Monorepo Layout

```text
src/
├── core/               # Pure Dart domain (FSRS-5, KanjiVG 0..109, stroke math, catalogs, lessons, sync, i18n)
├── app/                # Unified native Flutter client (Android, Linux, Windows, macOS, iOS)
├── mcp/                # Optional local read-only stdio MCP server for desktop AI assistants
└── backend/            # Optional self-hostable Go REST/JSON sync server
```

See [docs/architecture.md](docs/architecture.md), [docs/decisions/0001-initial-architecture.md](docs/decisions/0001-initial-architecture.md), and [docs/decisions/0002-flutter-dart-go-and-agnostic-core.md](docs/decisions/0002-flutter-dart-go-and-agnostic-core.md) for architectural details.

## Contributing

Contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) and [AGENTS.md](AGENTS.md) before opening a pull request. All PRs target `dev`.

## License, Code Signing & Data Attribution

- Source code is licensed under the **GNU General Public License v3.0** — see [LICENSE](LICENSE).
- Windows installers are currently unsigned. Their SHA-256 hashes are published in the release manifest for download verification.
- Open-source linguistic and stroke-order datasets (`KanjiVG`, `KANJIDIC2`) and fonts (`Noto Sans JP`, `Noto Serif JP`) are credited in [CREDITS.md](CREDITS.md).
