# Proposal

Owner: Claude Code

## Why

The run ends at 17:00 on a placeholder screen, so the player never does the thing the game
is about: reporting the incident the Japanese way (事象 → 原因 → 対策 → 再発防止, GDD §2 and
§10). The report form is the next step of the core loop and the input the grader and the
endings will need later.

## What Changes

- When the investigation clock reports "time up", the game shows a **report form** instead
  of the meeting placeholder.
- The form has four free-text sections, each with its Japanese term and English meaning:
  事象 What happened, 原因 Root cause, 対策 Immediate fix, 再発防止 Prevention.
- Each section accepts up to 600 characters (hard limit, read from a data file) and shows a
  live `<used> / 600` counter.
- Beside the sections, a **read-only list of the clues revealed this run** (same text and
  source as the clue cards), pinned clues first and marked "Pinned". The player writes
  from their investigation, not from memory, so a forgotten clue is not mistaken later for
  a hidden one (`hid_known_facts`, GDD §10). No pin, link or drag on the form.
- There is **no countdown** on the form: the investigation clock stays stopped and no timer
  is shown. The player takes as long as they want.
- The player can **Submit report** (enabled once any section has non-blank text) or
  **Submit nothing** (after a confirm step). Either choice is final for the run.
- The submitted report (four trimmed strings) or "no report" is stored in `GameState` for
  the later grader and ending changes. The report text is never written to the log; only
  `[report] submitted` or `[report] none`.
- After the choice, a placeholder screen says which choice was made. Grading and endings
  come in later changes.

Out of scope: AI grading, keyword fallback scoring, endings, the interactive clue board on
the form (pinning, linking, dragging), saving drafts, and checking that the text is
English (the form only asks for it).

## Capabilities

### New Capabilities
- `incident-report`: the 5 PM report form — its four sections, character limit, the
  read-only list of revealed clues, submit and submit-nothing choices, and the stored
  result.

### Modified Capabilities
- `run-flow`: "Time up moves the player to the meeting" now opens the report form, and the
  meeting placeholder moves to after the report choice.

## Impact

- New: `game/report/` (form scene and script, report data file, stored-report class),
  unit and integration tests.
- Changed: `game/run/run.gd` (time up → report form → placeholder),
  `game/run/meeting/meeting_placeholder.tscn` (text, small script), `game/game_state.gd`
  (stored report, cleared on reset), `game/tests/unit/test_jp_font_coverage.gd` (scan the
  new data file), and possibly the font subset if a section term is missing from it.
- Reads (no change): `GameState.revealed_fact_ids`, `ClueBoardState.pinned_ids()` and
  `ClueCard.from_fact()` for the clue list.
- `docs/gdd.md` §10: note the hard 600 limit, the submit-nothing confirm, and that the
  player sees their revealed clues while writing.
- No backend, prompt, project setting or export preset changes.
