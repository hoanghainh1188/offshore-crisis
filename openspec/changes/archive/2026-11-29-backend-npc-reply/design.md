# Design

## Context

- The game's dialogue data is public and static:
  - `game/dialogue/dialogue_offline.json` holds each NPC's questions, the question's fact,
    and "holds" / "does not hold" lines per attitude;
  - `game/case/templates/*.json` holds NPC names, roles, attitude pools and fact texts.
- `DialogueRules` already decides on the game side whether an NPC holds a question's fact.
  The `game-ai-client` change will send that decision as `fact_id`.
- `backend/` holds only a README. `prompts/` is empty. `.gitignore` already ignores
  `node_modules/` and `.env`.
- The repo is public, so the endpoint URL is effectively public. A script can fake any
  header, so origin checks only stop browsers.
- The game ships as a web build on itch.io, so its requests go through the browser and
  always carry an `Origin` header.

## Goals / Non-Goals

**Goals:**
- The endpoint can only rephrase lines that exist in the game: no client text reaches the
  model.
- The model's output is checked strictly enough that the game can show it or fall back,
  with no partial trust.
- Every branch is testable offline with a fake model.

**Non-Goals:**
- Anything in `game/`. That is `game-ai-client`.
- Strong abuse protection (accounts, signed tokens, persistent rate limits). We rely on
  the id contract, size and token caps, the origin rule, and a Vercel Firewall rate-limit
  rule plus a provider spend limit set up by Harry.

## Decisions

### D1. Ids in, text looked up on the server
Request: `{ template_id, npc_id, attitude, question_id, fact_id | null, history }`, with
`history: [{ question_id, fact_id | null }]` (max 3). The schema is a strict zod object:
extra fields are rejected. The backend resolves every id against `backend/data/` and
checks that they fit together:
- the NPC is in the template;
- the attitude is in the NPC's pool;
- the question belongs to the NPC;
- `fact_id` is `null` or equals the question's `fact`.
- Why: a public URL that takes free text is a free LLM proxy and a prompt-injection
  surface. With ids only, the worst a script can do is ask for rephrasings of lines
  already in the public repo, within the rate limit.
- History as ids: the prompt gets each earlier question's text and its pre-written line.
  The game may have shown an AI phrasing instead; that small mismatch is accepted. It
  keeps the request free of text and still gives the model context to avoid repeating
  itself.
  - Alternative: send the shown lines, capped by characters. Rejected because it brings
    free text back.
- Trust: the backend cannot check that the NPC really holds `fact_id` this run, because
  the Truth Sheet is per run and lives in the game. That is fine: all fact texts are public
  data, and the game validates the reply against its own expected reveal anyway.

### D2. The model rephrases `base_line`
`base_line` is `holds[attitude]` when `fact_id` is set, else `not_held[attitude]`, taken
straight from the dialogue data. The system prompt says:
- rephrase `base_line` only;
- keep the attitude;
- at most 2 sentences;
- no new holders, people, dates or numbers;
- never name the root cause;
- answer in JSON.
- Why: the curated lines were written so honest NPCs never mislead (PR #23 review). The
  prompt keeps that guarantee and only varies the wording.
- The prompt never contains variant descriptions or other facts. `buildPrompt()` is a
  pure function, so a test can assert this over every NPC and question in the data.

### D3. Strict reply check, `tone` dropped
The output schema is `{ line: string (1–300 chars), revealed_fact_ids: string[] }`.
`revealed_fact_ids` must equal the expected reveal exactly; otherwise the backend returns
502 `bad_model_output`.
- Why: if the model tags a fact it was not given, or misses the held one, its text cannot
  be trusted. The review asked for "fall back whenever any id is dropped". Enforcing it
  here keeps one simple rule, and the game will check again (defence in depth).
- `tone` is removed: nothing in the game reads it.
- The cheap prompt-test checks also run at runtime: at most 2 sentences, no NPC name and
  no number that is not in `base_line` or the fact text. They are deterministic and fast,
  and the game falls back on failure, so they directly enforce "honest answers must not
  mislead". `banned_phrases` stays in the prompt tests only (case-specific lists).

### D4. Data copy with a sync check
`npm run sync-data` (`backend/scripts/sync-data.ts`) copies
`game/dialogue/dialogue_offline.json` and `game/case/templates/*.json` into
`backend/data/`. A vitest test reads both sides and fails with the file name when the
bytes differ or a template is missing.
- Why: Vercel deploys from `backend/` as root, so the function cannot read `../game` at
  runtime. A committed copy plus a failing test is simple and visible in review.
- Alternative: build-time copy on Vercel. Rejected: needs the Vercel project root set to
  the repo, which is more setup for Harry and harder to test locally.

### D5. Origin required
`OPTIONS` from an allowed origin gets CORS headers. `POST` needs an `Origin` header that
is in `ALLOWED_ORIGINS`; a missing or unlisted origin gets 403 with no model call.
- Why: the web build always sends `Origin`. Requiring it blocks casual curl use. It is not
  real security (scripts can fake it), which is why D1 exists.
- Local testing with curl must pass `-H "Origin: http://localhost:8060"`. The README says
  so.

### D6. Backend shape
- Vercel Function `backend/api/npc-reply.ts`. A `vercel.json` rewrite makes the public
  path `/npc-reply`.
- Logic in `backend/src/`, so tests import plain functions:
  - `validate-request.ts`: zod schema, size cap, id resolution;
  - `game-data.ts`: loads `data/`, lookups;
  - `build-prompt.ts`;
  - `model-client.ts`: interface plus Anthropic implementation;
  - `check-reply.ts`;
  - `cors.ts`.
- Model from `NPC_MODEL`, default `claude-haiku-5-5`, the cheapest current model. Switch
  only if the prompt tests fail.
- `max_tokens` 200, timeout `MODEL_TIMEOUT_MS` (default 7000, below the game's planned
  8 s), no retry.
- Env vars: `ANTHROPIC_API_KEY`, `NPC_MODEL`, `NPC_PROMPT_VERSION` (default `v1`),
  `ALLOWED_ORIGINS` (comma list), `MODEL_TIMEOUT_MS`.
- Logs: one line per request with status, error code and duration ms. No prompt, no key,
  no body.

### D7. Prompt files and tests
`prompts/npc-reply/v1/` holds:
- `system.md` with the D2 rules;
- `schema.json` with the output shape;
- `tests/cases.json` with at least 8 cases written as id requests;
- `tests/config.json` with `runs_per_case: 3` and `min_case_pass_rate: 0.67` (each case
  passes when at least 2 of its 3 runs pass).

Checks per case:
- `max_sentences`, `exact_tags`, `banned_phrases`;
- `no_new_names`: NPC names from the template not present in `base_line` or the fact
  text;
- `no_new_numbers`: digit runs not present in `base_line` or the fact text.

The checks are plain functions in `backend/src/prompt-checks.ts`. They are unit-tested
offline and reused by the live script.

- Offline (`npm test`): cases parse, ids exist, and every check function has its own unit
  tests.
- Live (`npm run prompt-test`, needs a local `backend/.env`): each case runs 3 times. The
  script prints a line per run and a summary with the per-case pass rate, the overall
  fallback rate (runs that would produce `bad_model_output` or fail a check), and whether
  the threshold is met.
- Results go into the change notes; model mistakes go into `ai-failures/`.

## Risks / Trade-offs

- [Public endpoint still costs money per call] Mitigations:
  - the id contract and the 2 KB body cap;
  - the 200-token cap and one attempt per request;
  - a Vercel Firewall rate-limit rule and an Anthropic spend limit, which must be
    confirmed before the game gets a URL. Harry must also check that the Vercel plan
    supports the rule.
- [Model adds facts in text] → rephrase-only prompt, "no new information" checks, the
  exact-tag rule. The game falls back on any failure.
- [Data copy drift] → the sync test fails `npm test`. There is no CI yet, so task 4.1
  runs it as part of verification.
- [History mismatch: pre-written vs shown AI line] → accepted (see D1). Revisit in
  `game-ai-client` if playtests show repetition.
- [Live pass threshold is loose] `min_case_pass_rate` 0.67 with 3 runs lets a single case
  fall back up to 33% of the time. Accepted for the MVP because fallback is safe. Tighten
  it, or add runs, after the first playtest shows the real fallback rate.
- [Client asserts `fact_id`] See D1 "Trust": accepted on purpose, because fact texts are
  public and the game checks its own expected reveal.
- [History uses pre-written lines] See D1: intentional, to keep the request text-free.
- [Cold starts on Vercel] → covered later by the game's timeout and fallback.

## Migration Plan

1. Merge with no game changes. `main` behaves exactly as today.
2. Harry creates the Vercel project from `backend/`, sets the env vars, adds the
   rate-limit rule and the spend limit, and deploys.
3. Run `npm run prompt-test` and record the results.
4. Propose `game-ai-client`. The game gets a `backend_url` only after step 2 is confirmed.

Rollback: delete or pause the Vercel project. Nothing in the game depends on it yet.

## Open Questions

- Which exact itch.io origin the HTML5 build is served from. It is needed for
  `ALLOWED_ORIGINS` and known only after the first upload.
