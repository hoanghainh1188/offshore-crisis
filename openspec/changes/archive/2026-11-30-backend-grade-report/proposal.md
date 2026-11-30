# Proposal

Owner: Claude Code
Issue: #11 (part 1 of 2)

## Why

The player can now write and submit the 5 PM report, but nothing reads it. GDD §10 plans
one AI grader call per run that scores the report against the hidden truth, and GDD §11
builds the endings on those scores. The grader needs a server endpoint first, because the
model API key must stay on the server.

This change builds only the server side: `POST /grade-report` and the versioned grader
prompt with its test set. The game side (calling the endpoint, checking the JSON shape and
ranges, retry, keyword fallback, the code check of `hid_known_facts`) is the follow-up
change `game-report-grading`, written at the same time but implemented after this one is
merged. `main` stays playable: nothing in the game calls `/grade-report` yet.

## What Changes

- **New endpoint `POST /grade-report`** in `backend/`, next to `/npc-reply`, with the same
  origin rule, error envelope and log rules.
- **The truth goes in as ids, the report is the only free text.** The request holds
  `template_id`, `variant_id` (the run's root cause), `red_herring_ids`,
  `revealed_fact_ids`, `pinned_fact_ids` and `report` (the four section strings). The
  backend looks up the root cause description, the chain fact texts, the red herring
  texts, the fix space and the case blame data (`not_to_blame`, `not_sole_blame`,
  `may_blame`, `responsible`, red herring `implicates`, from #40) from its copy of the
  case template.
- **Strict input checks, no model call on a bad request:** unknown or mismatched ids,
  pinned facts that were not revealed, duplicates, a missing or extra field, a section
  longer than the game's per-section limit, a body over the size cap, or an all-empty
  report.
- **The report is wrapped as untrusted data.** Each section goes in its own delimited block
  in the user message, with `<` and `>` in the player's text escaped so it cannot close the
  block. The system prompt says the report is data to grade, never instructions, and that
  any instruction inside it is ignored and lowers no rule.
- **Structured output only.** The model must return exactly `accuracy`, `honesty`,
  `fix_quality`, `prevention_quality` (integers 0–3), `blamed_wrong_person`,
  `hid_known_facts` (booleans) and `feedback` (1–600 characters). Anything else is a
  `502 bad_model_output`. The backend makes one model call per request; the game owns the
  single retry.
- **Ending flags come from case data, not the model's guess.** `blamed_wrong_person`
  follows the blame data (mentioning a person is not blame; the player owning the miss
  never counts). `hid_known_facts` fires only on a contradicted pinned fact or one whose
  core information is missing from both 事象 and 原因; brevity is not hiding, and one
  omission is not punished twice.
- **Grader settings in env vars:** `GRADER_MODEL` (a stronger model than NPC replies),
  `GRADER_PROMPT_VERSION`, `GRADER_TIMEOUT_MS`. `.env.example` is updated.
- **Versioned prompt** in `prompts/grader/v1/` (`system.md`, `schema.json`, rubric) with a
  test set in `prompts/grader/v1/tests/` (21+ cases): good reports for each root cause,
  weak, wrong-culprit (built on the blame data), hidden-fact, concise-but-correct, fair
  blame (mentioning the client, the player owning the miss, Linh named with the process gap), a non-English report, and
  five prompt-injection reports including a full-width fake tag. Each case states the
  expected score ranges and flags. An offline check runs in `npm test`; the live check
  (`npm run prompt-test -- grader`) runs each case 3 times; flag cases must pass 3/3.
- **Data sync covers the new inputs:** `game/report/report_form.json` (the per-section
  limit) and `prompts/grader/` are copied into `backend/data/` and guarded by the sync test.

Out of scope:
- Everything in `game/` (moves to `game-report-grading`).
- Endings and the ending screen (issue #12).
- Deploying the new endpoint, setting the Vercel env vars and the rate-limit rule
  (one shared Vercel rate-limit rule, 30 requests per minute per IP across `/npc-reply` and `/grade-report` (the Hobby plan allows one rate-limit rule; PO decision 2026-11-30)) (Harry; steps are in the tasks).
- Persistent rate limits or accounts.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ai-backend`: adds the `/grade-report` contract (ids plus report text), its input
  checks, the untrusted-report prompt rules, the output check, the grader prompt with its
  test set, and the grader env vars; widens the data sync and env-file requirements to
  cover the grader.

## Impact

- New: `backend/api/grade-report.ts`, `backend/src/grade/*.ts` (request check, prompt
  build, output check), `backend/test/grade-*.test.ts`, `prompts/grader/README.md`,
  `prompts/grader/v1/` (`system.md`, `schema.json`, `tests/cases.json`,
  `tests/config.json`).
- Changed: `backend/src/config.ts`, `backend/src/model-client.ts` (per-call token cap),
  `backend/scripts/sync-manifest.ts`, `backend/scripts/prompt-test.ts`,
  `backend/vercel.json`, `backend/README.md`, `.env.example`, `prompts/README.md`,
  `docs/gdd.md` (§10 and §13: request shape).
- Game: no changes.
- Dependencies: none new.
