# Grader prompt

Scores the player's 5 PM incident report against the run's hidden truth, for
`POST /grade-report` (see `openspec/specs/ai-backend/spec.md`).

- One folder per version: `v1/`, `v2/`, … The backend loads the folder named by
  `GRADER_PROMPT_VERSION`.
- **Never edit a shipped version.** A prompt change makes a new folder, with its own tests.
- Each version holds `system.md` (rubric and rules), `schema.json` (the output shape sent
  to the model) and `tests/` (`cases.json`, `config.json`).
- Offline check: `npm test` in `backend/`. Live check (needs a local API key):
  `npm run prompt-test -- grader`.
- After editing anything here, run `npm run sync-data` in `backend/`.
