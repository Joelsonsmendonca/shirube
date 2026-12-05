# Contributing to Shirube

Thank you for your interest in contributing to Shirube!

## Development Workflow

1. **Branching:** All pull requests target the `dev` branch. Direct commits to `main` are blocked; `main` only receives release merges from `dev`.
2. **Language:** Keep all code, file names, identifiers, comments, documentation, tests, and commit messages in **English**.
3. **Localization (Open BCP-47 Registry, built-in `pt-BR`, `en`, `es`):** Every user-facing string must live in `src/core/lib/src/i18n/` with keys present in all built-in locales. The CI test suite fails on missing keys or placeholder mismatches. Community contributions adding new locale bundles (e.g., `ko`, `fr`, `de`) are welcome!
4. **Architecture Boundaries:**
   - Put pure business logic, FSRS-5 scheduling, KanjiVG stroke validation, catalogs, offline grammar, and sync rules in `src/core` (pure Dart, zero Flutter imports).
   - Never couple `src/app` directly to `src/backend` internals; communicate strictly via the OpenAPI REST/JSON contract.
   - Validate all external boundaries (API, backups, datasets, auto-update manifests, AI responses) with strict schemas rejecting unknown fields.
5. **Testing & Edge Cases:**
   - Include unit/regression tests for every change in `src/core` (`dart test`) and `src/backend` (`go test ./...`).
   - Include an `## Edge cases` section in your PR description explaining failure modes and how they are handled.
6. **Pre-commit Hooks:** Install local hooks before committing:

```bash
pre-commit install
```

## License

By contributing to Shirube, you agree that your contributions will be licensed under the [GNU General Public License v3.0](LICENSE).
