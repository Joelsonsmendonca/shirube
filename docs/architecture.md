# Shirube Architecture

Shirube is a local-first, API-first TypeScript monorepo targeting Android (S Pen), iOS (Apple Pencil), Web PWA, and Desktop PC (Tauri).

## Layers & Dependency Rules

```text
  src/frontend/mobile (Expo + Skia)      src/frontend/web (Vite + React + Tauri)
               \                                       /
                +--------- imports only --------------+
                                 |
                                 v
                       src/shared (Pure TS)
             (FSRS, KanjiVG, stroke math, sync engine,
              notifications math, Zod contracts, i18n)
                                 ^
                                 |
                src/backend (Fastify + Postgres + Drizzle)
             (Auth, Sync push/pull, Datasets, Mnemonics, Anki Queue)
```

1. **`src/shared`**: Pure TypeScript domain. Zero runtime imports from React, Expo, Fastify, or database drivers. Runs identically in Node, React Native, Browser, and Tauri.
2. **`src/backend`**: Optional self-hostable / cloud REST/JSON API (`/api/v1`) responsible for user accounts, JWT/refresh-token auth, multi-device offline-first sync (`push`/`pull`), versioned offline dataset distribution, personal mnemonics, and the cross-device Anki export queue.
3. **`src/frontend/mobile`**: Native Android & iOS client built with Expo, `@shopify/react-native-skia`, `react-native-gesture-handler` (`PointerType.STYLUS`), `expo-sqlite`, `expo-notifications`, `expo-secure-store`, and a local native Kotlin module for AnkiDroid's `AddContentApi`.
4. **`src/frontend/web`**: Web PWA and native PC Desktop wrapper (Tauri) using Vite, React, Tailwind CSS, HTML5 Canvas + `perfect-freehand`, local offline storage, and AnkiConnect (`http://localhost:8765`).

## Offline-First Sync Model

- Every device operates 100% offline in guest mode without an account.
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

All endpoints enforce strict Zod schemas for params, query, body, and response, scope every query by authenticated `user_id`, and return structured `UPPER_SNAKE_CASE` error codes translated on the client.
