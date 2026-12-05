# Contributing to Shirube

Thank you for your interest in contributing to Shirube!

## Development Workflow

1. **Branching:** All pull requests target the `dev` branch. Direct commits to `main` are blocked; `main` only receives release merges from `dev`.
2. **Language:** Keep all code, file names, identifiers, comments, documentation, tests, and commit messages in **English**.
3. **Localization (`pt-BR`, `en`, `es`):** Every user-facing string must live in `src/shared/i18n` with keys present in all three locales. The CI test suite fails on missing keys or placeholder mismatches.
4. **Architecture Boundaries:**
   - Put business logic, SRS scheduling, stroke validation, and sync rules in `src/shared`.
   - Never import `src/backend` from `src/frontend/*`.
   - Validate all external boundaries (API, backups, datasets, AI responses) with strict Zod schemas.
5. **Testing & Edge Cases:**
   - Include unit/regression tests for every change in `src/shared` and `src/backend`.
   - Include an `## Edge cases` section in your PR description explaining failure modes and how they are handled.
6. **Pre-commit Hooks:** Install local hooks before committing:

```bash
pre-commit install
```

## License

By contributing to Shirube, you agree that your contributions will be licensed under the [GNU General Public License v3.0](LICENSE).
