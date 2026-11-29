# NPC reply prompt

Used by `POST /npc-reply` in `backend/`. The backend loads the folder named by the
`NPC_PROMPT_VERSION` env var (default `v1`).

- `v<N>/system.md`: system prompt (hard rules for the model).
- `v<N>/schema.json`: JSON schema of the model output.
- `v<N>/tests/cases.json`: test cases, written as id requests like the real endpoint.
- `v<N>/tests/config.json`: how many live runs per case and the pass threshold.

## Versioning rule

- A shipped version is never edited. Any prompt change creates a new folder (`v2`, ...)
  in the same OpenSpec change that needs it, with its own test set.
- After editing anything here, run `npm run sync-data` in `backend/` (the backend reads a
  copy in `backend/data/`; `npm test` fails when the copy is out of date).
- Run `npm run prompt-test` in `backend/` with a local API key before switching
  `NPC_PROMPT_VERSION`, and record the summary in the change notes.
