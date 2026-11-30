# Prompts

Versioned LLM prompts used by `backend/`, one folder per prompt, one subfolder per version:

- `npc-reply/` — rephrases an NPC's pre-written line (`POST /npc-reply`).
- `grader/` — scores the 5 PM incident report (`POST /grade-report`).

Each version holds `system.md`, `schema.json` and a `tests/` set (`cases.json` with sample
inputs and expected results, `config.json` with the live pass thresholds). Never edit a
shipped version; a change makes a new version. After any edit, run `npm run sync-data` in
`backend/`. Offline checks run in `npm test`; live checks run with
`npm run prompt-test` (NPC replies) or `npm run prompt-test -- grader`.
