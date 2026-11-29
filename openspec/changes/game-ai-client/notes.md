# Notes

## Devlog — 2026-11-29 (proposal)

- Proposed the game side of AI phrasing, moved out of `backend-npc-reply`.
- Reply check is strict: any extra or missing tag falls back (no silent drop).
- Ships with an empty `backend_url`; the real URL waits for the deploy gate.
