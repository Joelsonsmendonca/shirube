# ADR 0001 — Initial Product, Architecture, and MVP Scope

**Status:** Accepted  
**Date:** 2026-12-05

## Context

We are building **Shirube**, an open-source Japanese learning companion to Anki optimized for stylus writing (Samsung Galaxy S25 Ultra S Pen, Apple Pencil) and PC/Web use, targeting 100% offline capability while also supporting user accounts and cross-device sync.

## Decisions

1. **Language & Stack:** 100% TypeScript monorepo (`pnpm` workspaces) rather than Python, enabling native Android/iOS, Web, Desktop, and API from one language.
2. **Build vs. Fork:** Build from scratch composing open-source datasets and libraries (`KanjiVG`, `JMdict`, `KANJIDIC2`, `ts-fsrs`, `perfect-freehand`, `@shopify/react-native-skia`) rather than forking an existing monolithic app.
3. **License:** GNU GPL v3.0 (`LICENSE`), with Creative Commons dataset attributions in `CREDITS.md` and the in-app About screen.
4. **Monorepo Layout:** `src/shared` (pure TS domain), `src/backend` (Fastify + PostgreSQL + Drizzle + Docker Compose), `src/frontend/mobile` (Expo React Native + Skia), `src/frontend/web` (Vite + React PWA + Tauri Desktop).
5. **Repository & App Languages:** 100% English for all internal code, docs, commits, and error codes; app screens localized in `pt-BR`, `en`, and `es` with blocking parity tests.
6. **100% Offline Local-First + Product Sync:** Full offline core with zero login required; optional user accounts with JWT (15m) + rotated opaque refresh token + Argon2id + strict `user_id` isolation + append-only idempotent FSRS sync (`POST /api/v1/sync/push`, `GET /api/v1/sync/pull`) + `ALLOW_PUBLIC_REGISTRATION` toggle for self-hosting.
7. **Module 1 (MVP) Scope:** 46 Hiragana + 46 Katakana + Dakuten/Handakuten + Yoon + Confusable Pairs in 3–5 character batches, 3-step flow (Visual Mnemonic + embedded offline audio → Guided KanjiVG Tracing → Non-punitive Freehand Recall with Ghost Hint & overlay self-assessment via `ts-fsrs`), automatic stylus-only palm rejection (`PointerType.STYLUS`), and smart 100% offline local daily notifications (`expo-notifications`).
8. **Future Modules:** Native offline AnkiDroid module (`AddContentApi`) on Android + AnkiConnect on PC + `.apkg` export; BYOK AI (`SecureStore`) for Grammar Lab and Graded Reader; versioned offline `JMdict`/`KANJIDIC2` SQLite dataset packages.
9. **Governance:** Hard rules, TDD on high-risk slices, pessimistic edge-case planning, `dev` → `main` branch protection, pre-commit secret scanning (`detect-secrets` + Portuguese secret guard), and `ai-memory` configured via `.ai-memory.toml` + `AGENTS.md` + `CLAUDE.md`.

## Consequences

- Delivery proceeds in vertical slices: **Slice 1** (`src/shared` domain + `src/backend` core/auth/sync) → **Slice 2** (`src/frontend/mobile` Android/iOS MVP) → **Slice 3** (`src/frontend/web` Web PWA + Tauri Desktop).
- No new runtime dependency is added without owner approval.
