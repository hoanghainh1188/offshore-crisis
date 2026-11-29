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
