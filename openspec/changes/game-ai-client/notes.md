# Notes

## Devlog — 2026-11-29 (proposal)

- Proposed the game side of AI phrasing, moved out of `backend-npc-reply`.
- Reply check is strict: any extra or missing tag falls back (no silent drop).
- Ships with an empty `backend_url`; the real URL waits for the deploy gate.

## Devlog — 2026-11-29 (revision after PR #33 review)

- Native builds send no `Origin`: deferred to the PC-build change; task 4.3 uses the web export.
- Clue board key is ignored while a reply is pending (new `clue-board` delta, D8).
- Added: pure response mapping with tests, type checks, `unknown_error`, reset while waiting, stop rule.
