# Notes

## Devlog — 2026-11-29 (proposal)

- Proposed the 5 PM report form: four sections (事象 原因 対策 再発防止), hard 600-character cap from data, no countdown.
- Submit report needs some text; Submit nothing asks to confirm; one choice per run, stored in `GameState`.
- Grading and endings stay out; the meeting placeholder now only says which choice was made.

## Devlog — 2026-11-29 (revision after PR #35 review)

- PO decision: a read-only list of revealed clues (pinned first) sits beside the sections, so the report is written from the investigation, not memory.
- Added risks: paste on the web build (typing-only fallback) and Vietnamese diacritics missing from the JP subset font.
- Added `Owner: Claude Code`; duplicate issue #10 closed in favour of #34.

## For the `report-grading` change

- **Character counts differ.** Godot's `String.length()` counts Unicode code points; the
  TypeScript backend's `string.length` counts UTF-16 code units. A report at the 600 limit
  with emoji or other characters outside the BMP is longer on the backend side. The
  backend limit must count code points (`[...text].length`) or allow headroom (up to 2×).
- **Non-English text.** The form asks for English but does not enforce it. Japanese
  kanji and Vietnamese diacritics outside the font subset may show as boxes on web; the
  grader prompt should still accept such text. A Latin Extended fallback font is a
  candidate follow-up.

## Devlog — 2026-11-29 (implementation)

- Added `game/report/` (`ReportFormData` + JSON, `IncidentReport`, `ReportClueList`, `ReportLog`, `ReportForm` scene) and `MeetingPlaceholder.show_choice`. `Run` now goes time up → form → `GameState.set_report` → meeting.
- Rebuilt the JP subset font (事象 原因 対策 再発防止 were missing; `tools/subset_jp_font.py` now also scans `game/report/*.json`). The form uses `artifacts/viewer_theme.tres`, like the viewer and dialogue panel, because the web build showed the kanji as boxes without it.
- Code review fixes: the limit now cuts only the inserted span (paste mid-text or over a selection keeps existing text), a modifier key alone does not arm typing, and a broken data file still allows Submit nothing. Known: hitting the limit clears that section's undo history.
- GUT: 425/425 pass. Layout test and screenshot at 640×360 with the longest facts: `report_form_640x360.png`.

### Web check (task 5.1, Chromium in the Claude desktop browser pane, short local clock)

- Pass: kanji labels draw; real key presses type; Tab moves between sections; the counter updates; copy and paste inside the form work; Submit nothing opens the dialog with Cancel focused and Enter cancels; Submit report shows "You handed in your report."; the console shows only `[report] submitted` and no report text.
- Not verified: **pasting text copied outside the game**. The pane denies page clipboard access, so Godot logs `Setting OS clipboard is only possible from an input callback` on copy, and outside text cannot be put on the clipboard. **Firefox not checked.** Antigravity QA: please check paste from another app in Chrome and Firefox. If it fails, the form works with typing only (design risk), and we log it in `playtest/`.
- The pane's synthetic text insertion (no key events) does not reach Godot web. Real keyboards send key events, so this is expected; IME input stays out of scope.

## Devlog — 2026-11-29 (archive)

- Antigravity QA passed: 425/425 GUT, all 32 scenarios, no bugs (`playtest/qa-report-form.md`).
- Synced: new main spec `incident-report` (10 requirements); `run-flow` "Time up" now opens the report form.
- Still open: paste from another app on Chrome/Firefox web builds was not checked by hand (typing-only fallback is an accepted risk).
