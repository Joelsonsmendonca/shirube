# Improvement backlog

Work found by reading the code, tracked here as it ships. Out of scope for now: multi-device sync and the web build.

## Status

Done: notebook data loss, hardcoded UI strings, AI tutor error handling, onboarding, Settings grouping, persisted stylus mode, romaji toggle in the reader, the Ollama context window and connection test, the stable reader layout, the activity panel, notebook export, the progress card, the short session, recent mistakes, microphone pronunciation practice and labels on every back button.

Remaining: navigation naming (needs an owner choice), the primary button contrast below, and the large file split.

Open finding from the accessibility audit: white text on the `accentIndigo` filled buttons ("Review now", "Start practice") has a 3.23:1 contrast ratio on the dark theme, below the 4.5:1 WCAG AA minimum. Fixing it means changing the primary action colour, so it needs an owner decision.

## High priority

1. **Notebook data loss.** `SavedNotebookPage.decodeList` silently drops corrupt JSON and any page it cannot parse. `savePage` and `deleteNotebookPage` then rewrite the whole list from what survived, which permanently erases the dropped pages. Violates hard rules 4 and 7. Needs a failing regression test first.
2. **Hardcoded UI strings.** `'OK'` in `ai_tutor_dialog.dart` and `'Wi-Fi / USB'` in `settings_screen.dart` bypass `t()`.
3. **AI tutor error handling.** The dialog only catches `DomainError`, so any other exception leaves the spinner running with no message. `OsSecureVault.readApiKey` swallows secure storage failures and reports a missing key instead (hard rule 4).

## Onboarding (does not exist today)

There is no first-run detection. The placement quiz is reachable only from the home "Already know kana?" button and from settings.

1. Choose the UI language (pt-BR, en, es) before any other screen.
2. Ask whether the learner already knows hiragana, then route to the 10-question placement quiz or to the start of the path.
3. First stroke: show pen versus finger and the toggle, and ask whether the learner is left-handed.
4. Ask for notification permission with a clear reason, not at launch.
5. State in one sentence that everything works offline with no account.
6. End on one action, such as the first 3-minute lesson.

## Usage experience

- **Reader controls.** The furigana and romaji controls wrap to a second line at narrow widths and the text jumps when furigana is toggled. The romaji toggle already moved into the reader; the layout jump is not solved in general.
- **AI tutor setup.** Add a connection test and a picker for installed Ollama models. Typing the model name by hand fails only as a timeout or HTTP error.
- **Settings.** Group options by topic; reader, AI, MCP and appearance share one scroll.
- **Stylus mode.** `stylusOnly` is in memory only. After a restart, palm touches are accepted until the pen touches the screen again.
- **Navigation naming.** Align "Kana Batches" with Study, Words, Grammar and Settings.

## Maintenance

- **Large files** (hard rule 10): `kana_studio_screen.dart` (1555 lines), `home_screen.dart` (1547), `notebook_screen.dart` (1396), `review_session_screen.dart` (1261), `app_controller.dart` (1152), `settings_screen.dart` (1069). Splitting requires characterization tests first (hard rule 1).
- **`on Object` blocks** in services: most carry a justifying comment (audio, widget, notifications). Audit each for failures the user should see.
- **Accessibility.** `Semantics` appears in 5 files and `tooltip` in 13. No screen reader audit has been done.

## New features

- **Progress panel** per level: strokes, words and readings completed.
- **Short session mode** of about 5 minutes, using the existing daily batch limit.
- **Pronunciation practice with the microphone**, compared against the sentence audio. Needs a new dependency, so it needs owner approval.
- **Export a notebook page** as an image or PDF.
- **Recent mistakes list** in review, built from the existing FSRS history.
- **Shareable progress card** as an image, without personal data beyond what the learner chooses to show.

## Already exists (not backlog)

- Android home widget (`ShirubeWidgetProvider.kt`).
- Stylus palm rejection through `setStylusOnly(true)` once the pen first touches the canvas.
- Keyboard shortcuts in the review, lesson, word practice and kana studio screens.
