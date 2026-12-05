# Shirube (標)

Open-source, local-first Japanese learning companion for **Android** (with native S Pen support), **iOS** (Apple Pencil), **Web**, and **Desktop PC** (Linux, Windows, macOS).

Shirube is designed to **complement Anki — not replace it**. It solves what flashcard decks alone do poorly: visual mnemonics before drawing, guided stroke-order muscle memory via KanjiVG, non-punitive freehand recall with FSRS, offline daily reminders, native AnkiDroid/AnkiConnect export, optional multi-device sync, and BYOK AI modules for logic-based grammar and graded reading.

## Core Principles

- **100% Offline Local-First:** Use the full core app in airplane mode with zero account required.
- **Stylus-First Dark Mode:** Native GPU drawing (`@shopify/react-native-skia`) on mobile with automatic S Pen / Apple Pencil palm rejection and pressure sensitivity, plus HTML5 Canvas (`perfect-freehand`) on Web & Desktop.
- **Companion to Anki:** Built-in `ts-fsrs` for lightweight Kana & writing practice, plus 1-tap offline export to **AnkiDroid** (Android native API), **AnkiConnect** (Desktop), and `.apkg` (iOS/universal).
- **Optional Sync & Self-Hostable Product:** Create an account (or self-host the REST API with Docker Compose) for seamless offline-first sync across phone, tablet, web, and PC.
- **Sustainable Open-Source AI (BYOK):** Core learning features are 100% free and offline. Optional Grammar Lab and Graded Reader modules use Bring Your Own Key (Gemini / OpenAI-compatible / local Ollama), stored exclusively in OS secure storage.
- **Multilingual UI:** Ships in **Brazilian Portuguese (`pt-BR`)**, **English (`en`)**, and **Spanish (`es`)** from day one.

## Roadmap

1. **Module 1 — Kana Studio (MVP):** 46 Hiragana + 46 Katakana + Dakuten/Handakuten + Yoon + Confusable Pairs (`シ/ツ`, `ソ/ン`, `ぬ/め`) in small 3–5 character batches:
   1. Visual Mnemonic + embedded offline audio
   2. Guided KanjiVG Tracing (animated stroke order, gentle non-blocking hints)
   3. Freehand Recall with instant Ghost Hint + visual overlay self-assessment (`Again / Hard / Good` via `ts-fsrs`)
   4. Smart offline daily study reminders
2. **Module 2 — Logical Grammar Lab (BYOK AI):** Structured JLPT N5 → N3 progression with syntactic formulas and active recall exercises.
3. **Module 3 — On-Demand Graded Reader (BYOK AI + Offline JMdict):** Short stories constrained to unlocked vocabulary/grammar with tap-to-inspect furigana and meanings.
4. **Module 4 — Anki Bridge:** Native offline AnkiDroid integration on Android, AnkiConnect on PC Desktop/Web, and `.apkg` export.

## Monorepo Layout

```text
src/
├── shared/             # Pure TypeScript domain (FSRS, KanjiVG, stroke math, sync engine, Zod contracts, i18n)
├── backend/            # Fastify + PostgreSQL + Drizzle REST/JSON API (auth, sync, datasets, Anki queue)
└── frontend/
    ├── mobile/         # Expo (React Native + Skia) native Android & iOS app
    └── web/            # Vite + React PWA + Tauri Desktop app (Linux/Windows/macOS)
```

See [docs/architecture.md](docs/architecture.md) and [docs/decisions/0001-initial-architecture.md](docs/decisions/0001-initial-architecture.md) for architectural details.

## Contributing

Contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) and [AGENTS.md](AGENTS.md) before opening a pull request. All PRs target `dev`.

## License & Data Attribution

- Source code is licensed under the **GNU General Public License v3.0** — see [LICENSE](LICENSE).
- Open-source linguistic and stroke-order datasets (`KanjiVG`, `JMdict`, `KANJIDIC2`) are credited with their respective Creative Commons licenses in [CREDITS.md](CREDITS.md).
