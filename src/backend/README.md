# Shirube Optional Backend (`src/backend`)

Optional self-hostable / cloud REST API (`/api/v1`) built with **Go**:

- **Router & Strict Validation / OpenAPI 3.1:** `chi` + `Huma` (rejects unknown fields)
- **Database & Migrations:** PostgreSQL + `pgx/v5` + `sqlc` (compile-time checked SQL) + `goose` (forward-only SQL migrations)
- **Security:** Argon2id password hashes, 15-minute JWT access tokens, rotated opaque refresh tokens, mandatory authenticated `user_id` scoping on every query, and `ALLOW_PUBLIC_REGISTRATION` toggle
- **Offline-First:** Completely optional; `src/app` runs 100% offline with zero server required.

Implemented after the offline core (`src/core`) and Flutter app (`src/app`) milestones.
