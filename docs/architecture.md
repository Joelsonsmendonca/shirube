# Shirube Architecture

Shirube is a local-first, API-first monorepo built with **Flutter (Dart)** for all native clients and **Go** for the optional self-hostable sync backend.

## Layers & Dependency Rules

```text
           src/app (Flutter: Android, iOS, Linux, Windows, macOS, Web)
                                   |
                         imports pure Dart domain
                                   v
                      src/core (Pure Dart: shirube_core)
          (FSRS-5, KanjiVG 0..109 & stroke math, language-agnostic
           catalog, dynamic mini-words, offline grammar, local-tz
           notifications, append-only sync, strict backup, i18n,
           auto-update SHA-256 & optional BYOK AI Tutor contracts)

                         REST/JSON + OpenAPI 3.1
                                   ^
                                   | (optional, zero server required)
                                   v
          src/backend (Go: chi + Huma + sqlc + pgx/v5 + goose + Postgres)
             (Auth, Sync push/pull, Datasets, Mnemonics, Anki Queue)
```

1. **`src/core`**: Pure Dart domain package (`shirube_core`). Zero runtime imports from Flutter, UI widgets, or platform channels. Runs identically in `dart test`, Android, iOS, Linux, Windows, macOS, Web, and the future local `shirube-mcp` CLI.
2. **`src/app`**: Unified native Flutter application targeting Android (S Pen `PointerDeviceKind.stylus` + Kotlin MethodChannel for AnkiDroid `AddContentApi`), iOS (Apple Pencil), Linux (GTK), Windows (Win32), macOS (Cocoa), and Web (Wasm/CanvasKit). Uses Impeller/Skia `CustomPainter` for identical 120 fps calligraphic strokes everywhere, local SQLite storage, local offline notifications, OS secure storage for optional BYOK keys, and serverless GitHub Releases auto-update.
3. **`src/backend`**: Optional self-hostable / cloud REST/JSON API (`/api/v1`) written in **Go** (`chi` + `Huma` strict validation/OpenAPI 3.1 + `sqlc` + `pgx/v5` + `goose` + PostgreSQL) responsible for user accounts, JWT/refresh-token auth, multi-device offline-first sync (`push`/`pull`), versioned offline dataset distribution, personal mnemonics, cross-device Anki export queue, and optional future server-side AI streaming/quotas.
4. **Local MCP Companion (`shirube-mcp`, Module 2)**: Optional local `stdio` MCP binary sharing the local SQLite database (read-only by default) so external desktop AI agents can query FSRS weak spots and build personalized drills.

## Language-Agnostic Core Design

- **Open BCP-47 UI/Mnemonic Registry:** `src/core` resolves locales dynamically (`ko-KR` -> `ko` -> `en`) without hardcoding a closed locale enum. Built-in bundles (`pt-BR`, `en`, `es`) enforce 100% key and placeholder parity in CI; adding any new UI language requires only registering a translation/mnemonic bundle.
- **Script-Agnostic Study Engine:** Catalog items carry `language` and `script` metadata (e.g. `ja` + `hiragana` / `katakana` / `kanji`). FSRS, stroke validation, dynamic mini-word unlocking, and sync operate purely on item IDs and character sets.

## Offline-First Sync Model

- Every device operates 100% offline in guest mode without an account or server.
- **Append-Only Reviews:** Each FSRS review creates an immutable event keyed by a client-generated UUID (`review_id`). Syncing across devices merges review logs idempotently and recomputes FSRS state deterministically so offline sessions on phone and PC never overwrite each other.
- **Monotonic Pull Cursor:** The server assigns a monotonic `server_seq` on receipt so client clock skew never misses delta updates during `GET /api/v1/sync/pull?since=<seq>`.
- **First Sign-In Safety:** When a guest with local offline progress signs into an account for the first time, the UI prompts explicitly to merge local progress into the account or replace local data with cloud state.

## REST API Contract (`/api/v1`)

| Resource | Endpoints |
| --- | --- |
| **Auth** | `POST /api/v1/auth/register`, `POST /api/v1/auth/login`, `POST /api/v1/auth/refresh`, `POST /api/v1/auth/logout`, `GET /api/v1/auth/me`, `PATCH /api/v1/auth/me`, `DELETE /api/v1/auth/me` |
| **Sync** | `GET /api/v1/sync/status`, `POST /api/v1/sync/push`, `GET /api/v1/sync/pull?since=<seq>` |
| **Datasets** | `GET /api/v1/datasets/manifest`, `GET /api/v1/datasets/:name` |
| **Mnemonics** | `GET /api/v1/mnemonics`, `GET /api/v1/mnemonics/:char`, `PUT /api/v1/mnemonics/:char`, `DELETE /api/v1/mnemonics/:char` |
| **Anki Queue** | `GET /api/v1/anki-queue`, `POST /api/v1/anki-queue`, `DELETE /api/v1/anki-queue/:id`, `POST /api/v1/anki-queue/mark-synced` |
| **Health** | `GET /health` |

All endpoints enforce strict schema validation rejecting unknown input fields (`Huma` / OpenAPI 3.1), scope every SQL query by authenticated `user_id` (`sqlc`), and return structured `UPPER_SNAKE_CASE` error codes translated on the client.
