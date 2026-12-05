# ADR 0002 — Flutter/Dart Unified Client, Go Optional Backend, Language-Agnostic Core, and Zero-Beginner MVP Pedagogy

**Status:** Accepted  
**Date:** 2026-12-05  
**Supersedes:** Architecture stack items 1, 4, and 7 of [ADR 0001](0001-initial-architecture.md)

## Context

Before installing dependencies or writing runtime code, the owner decided to unify all client platforms into a single truly native GPU-rendered application (avoiding WebView wrappers on Linux, Windows, and macOS), decouple the optional self-hostable backend for minimal footprint and future managed AI scalability, make the domain core open to any UI and study language, and enrich the MVP pedagogy so complete beginners move from isolated Kana to real words and foundational sentences offline.

## Decisions

1. **Unified Native Client — Flutter (Dart) (`src/app`):** Single native codebase targeting **Android** (S Pen `PointerDeviceKind.stylus`), **iOS** (Apple Pencil), **Linux** (GTK), **Windows** (Win32), **macOS** (Cocoa), and **Web** (Wasm/CanvasKit) with one Impeller/Skia drawing engine at 120 fps.
2. **Pure Domain Package — Dart (`src/core`):** Pure Dart package (`shirube_core`) with zero Flutter or platform imports, containing FSRS-5, KanjiVG `0..109` parser and gentle stroke validator, language-agnostic catalogs, dynamic mini-word unlocking, zero-beginner offline grammar lessons, local-timezone notification scheduler, append-only sync reducer, strict backup validation, auto-update SHA-256 verification contracts, and optional BYOK AI Tutor contracts.
3. **Optional Self-Hostable Backend — Go (`src/backend`):** Decoupled REST/JSON API (`/api/v1`) built with **Go** (`chi` + `Huma` strict validation & OpenAPI 3.1 + `sqlc` + `pgx/v5` + `goose` + PostgreSQL) for optional multi-device sync, accounts, versioned dataset distribution, and future server-side managed AI streaming/quotas. The app remains 100% offline-first with zero server required.
4. **Serverless Auto-Update:**
   - **Android:** GitHub Releases in-app APK updater with mandatory SHA-256 verification and fixed release keystore in CI secrets so updates preserve local SQLite progress; optional Shorebird Dart OTA layer later.
   - **Desktop (Linux, Windows, macOS):** GitHub Releases (`latest.json` + SHA-256) built via GitHub Actions matrix (`ubuntu`, `windows`, `macos`).
   - **Web:** PWA Service Worker auto-update.
   - **Offline resilience:** Version checks time out in 5 seconds and fail silently in the background.
5. **Language-Agnostic Core:**
   - **UI & Mnemonic Localization:** Open BCP-47 registry (`String` locale codes) with fallback chain (e.g., `ko-KR` -> `ko` -> `en`). Ships with `pt-BR`, `en`, and `es` enforced by blocking 100% key and placeholder parity tests, while new languages require only adding a translation bundle.
   - **Study Engine:** `srs`, `stroke`, `sync`, and `catalog` tag every item with `language` + `script` (e.g., `ja` / `hiragana`, `katakana`, `kanji`). MVP ships Japanese content, leaving the door open for additional scripts/languages (e.g., Korean Hangul) as content packs.
6. **MVP Pedagogy Additions (100% Offline):**
   - **Dynamic Real Mini-Words:** After each 3–5 character Kana batch, dynamically unlock real words composed 100% of already-learned characters (works even when skipping/reordering batches).
   - **Zero-Beginner Grammar Track (Pre-N5 / Early N5):** 10–12 curated offline lessons (`A は B です`, negation/question `か`, `これ/それ/あれ`, `の`, `も/と`, `が` vs. `は`, `を` + basic verbs, `に/で/へ`, `います/あります`, `-い`/`-な` adjectives) with word-by-word breakdowns and FSRS-5 active recall drills.
7. **Optional AI & Agent Integration (100% Opt-In):**
   - **In-App BYOK AI Tutor (MVP contract):** Optional `AiTutorClient` supporting Gemini, OpenAI-compatible endpoints, and local Ollama, with API keys stored solely in OS secure storage (`SecureStore`), strict timeouts, and zero PII sent in prompts. Hidden when unconfigured.
   - **Local Desktop MCP Server (`shirube-mcp`, next milestone):** Optional `stdio` MCP binary reading the local SQLite database (read-only by default) so external PC agents (Claude Code, Antigravity, Cursor) can inspect FSRS weak points and generate tailored practice.

## Consequences

- `src/shared`, `src/frontend/mobile`, `src/frontend/web`, and TypeScript workspace manifests are replaced by `src/core` (Dart), `src/app` (Flutter), and `src/backend` (Go).
- All `src/core` high-risk logic is implemented with TDD and minimal dependencies (`xml`, `uuid`, `meta`, `test`, `lints`) plus a pure, auditable Dart FSRS-5 engine.
