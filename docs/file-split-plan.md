# File split plan

Goal: every Dart file in `src/app` at **300 lines or fewer**, with no behaviour change. Today 26 of 58 files in `lib/` and 1 of 53 in `test/` are above that.

This refactor uses a multi-agent setup by owner decision. It is an exception to the "direct delivery" default in `AGENTS.md` and applies only to this plan.

## Agents and roles

| Role | Claude Code | Codex CLI | Antigravity CLI (`agy`) |
|---|---|---|---|
| Orchestrator: plans cuts, reviews diffs, commits | Claude Opus 5.5 | `gpt-6.3-astra` | Claude Opus 5.5 (offered in `agy`), or the top Gemini 4 tier on the plan |
| Implementer: characterization tests and extraction | Claude Sonnet 5.5 | `gpt-6.2-sol` | Claude Sonnet 5.5, or the mid Gemini 4 tier |
| Runner: gates, line counts, leftover greps | Claude Haiku 5.5 | `gpt-6-luna` | The fastest Flash tier on the plan |

The Codex names come from the official subagents page. The Antigravity model list changes by plan and the public sources disagree, so confirm it with `agy models` before the first run.

## Loop for each file

1. **Orchestrator** reads the file and writes the cut list: the target files, what moves to each one and the expected line counts.
2. **Implementer** writes characterization tests for any behaviour the file has that existing tests do not cover. The orchestrator checks that the tests pass on the current code and fail when that behaviour is broken on purpose.
3. **Implementer** moves the code. It never edits tests, except for import paths.
4. **Runner** runs `dart format --set-exit-if-changed`, `dart analyze --fatal-infos`, the core and app test suites and the line count. It reports the results without fixing anything.
5. **Orchestrator** reviews the diff and checks that code only moved. It runs the gates again itself before trusting the runner, then commits. Each file gets one commit.

Files in a group are done one at a time. The next group starts only after the owner approves the previous one.

## Groups

Groups are ordered from lowest to highest risk.

| Group | Files (current lines) | Kind of cut |
|---|---|---|
| 1. Widgets | `visual_cue_painters` 789, `kanjivg_glyph_view` 390, `word_detail_sheet` 386, `calligraphy_canvas` 378, `word_visual_badge` 377, `exercise_view` 373 | One painter or sub-widget per file |
| 2. Short screens | `mini_words_screen` 519, `word_practice_screen` 476, `placement_quiz_screen` 444, `confusable_pairs_screen` 408, `onboarding_screen` 398 | Steps and cards out to widgets |
| 3. Mid screens and reader | `lesson_player_screen` 711, `kana_sprint_screen` 637, `word_write_screen` 604, `story_reader` 583, `visual_cues_screen` 578, `test/reading_test` 614 | Phases and controls out to widgets; the test file splits by feature |
| 4. Large screens | `home_screen` 875, `settings_screen` 1175, `notebook_screen` 1444 | Private widgets, sheets and navigation actions into `widgets/<screen>/` |
| 5. Study flows | `kana_studio_screen` 1556, `review_session_screen` 1268, `batch_fixation_screen` 1034 | Each phase and view becomes a widget; the step logic stays in the screen |
| 6. State and data | `ai_tutor_http_client` 476, `local_store` 851, `local_sync_service` 862, `app_controller` 1212 | Split by use case. Queue building moves to a pure class in `src/core`. Before any change, the orchestrator presents the design for owner approval |

## Done when

- Every file in the group has 300 lines or fewer.
- The test count is the same or higher, and no assertion changed.
- `dart format`, `dart analyze --fatal-infos` and both test suites pass.
- No new dependency is added, and there is no `part`/`part of` (each new file is its own library).

## Edge cases

- **Private names become public:** moved classes lose the leading underscore. They go under `widgets/<screen>/` and are imported only by that screen.
- **State reached from moved code:** a moved widget receives values and callbacks; it never holds the parent's `State`. `mounted` and `context.mounted` checks stay with the code that awaits.
- **Visual regressions tests do not catch:** there are no golden tests. After each group, the orchestrator runs the Linux debug build and checks the touched screens.
- **Why-comments lost in the move:** the review step diffs comments as well as code.
- **Circular imports between new files:** shared types go into their own small file.
- **Runner reporting a false green:** the orchestrator always reruns the gates before committing.
- **Two agents editing the same file:** only one implementer works at a time, on one file.
- **Group 6 data paths (backup, migration, sync):** hard rule 1 applies. Characterization tests come first, including corrupt and future-version inputs, and SQLite schemas and migrations are not touched.
