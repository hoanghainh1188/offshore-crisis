# Backend

A small Node + TypeScript service on Vercel. It holds the model API key and gives the game
two endpoints: `POST /npc-reply`, which rephrases an NPC's pre-written line in the NPC's
attitude, and `POST /grade-report`, which scores the player's 5 PM incident report. See
`docs/gdd.md` §7, §10 and §13 and the `ai-backend` spec.

The game calls both endpoints through `AIClient`: `/npc-reply` for NPC questions and
`/grade-report` once per submitted report. The shipped game points at the production URL
(`https://offshore-crisis-backend.vercel.app`, set in `game/ai/ai_config.tres`).

## Endpoint: `POST /npc-reply`

The request holds **ids only**. Any extra field is rejected.

```json
{
  "template_id": "wrong_delivery",
  "npc_id": "linh",
  "attitude": "defensive",
  "question_id": "linh_ticket_wording",
  "fact_id": "fact_lit_ticket_calendar",
  "history": [{ "question_id": "linh_release_work", "fact_id": null }]
}
```

- `fact_id` is the question's fact when the game decided this NPC holds it, otherwise
  `null`.
- `history` holds up to 3 earlier questions with the same NPC.
- The backend looks up all text from `data/`: the NPC name and role, the question, the
  fact, and the pre-written `base_line` for holds or not-held and the attitude. It never
  puts client text into the prompt.

Success (`200`):

```json
{ "ok": true, "reply": { "line": "...", "revealed_fact_ids": ["fact_lit_ticket_calendar"] } }
```

`revealed_fact_ids` always equals `[fact_id]`, or `[]` when `fact_id` is `null`. Any other
model output is rejected.

Errors are always `{ "ok": false, "error": "<code>" }`:

| Status | Code | When |
|---|---|---|
| 400 | `bad_json` | Body is not JSON |
| 400 | `bad_request` | Missing or extra field, wrong type, more than 3 history entries |
| 400 | `unknown_id` | Unknown or mismatched template, NPC, attitude, question or fact |
| 403 | `forbidden_origin` | `Origin` header missing or not in `ALLOWED_ORIGINS` |
| 405 | `method_not_allowed` | Anything but `POST` / `OPTIONS` |
| 413 | `too_large` | Body over 2 KB |
| 502 | `bad_model_output` | Model output is not the expected JSON or has the wrong tags |
| 502 | `provider_error` | The model provider failed (its message is never returned) |
| 503 | `not_configured` | `ANTHROPIC_API_KEY` is empty |
| 504 | `timeout` | The model took longer than `MODEL_TIMEOUT_MS` |
| 500 | `internal_error` | Unexpected bug or bad server config |

Each request makes at most one model call, with `max_tokens` 200, thinking off and no
retry. The log gets one line per request: method, status, error code and duration. A
`provider_error` line also gets the provider's HTTP status and error class, so a bad key
(401) can be told apart from an outage. The log never holds the body, prompt, key or the
provider's message. Responses always send `Cache-Control: no-store` and `Vary: Origin`.

## Endpoint: `POST /grade-report`

The request holds the run's truth as **ids** plus the four report sections, which are the
only free text. Any extra field is rejected.

```json
{
  "template_id": "wrong_delivery",
  "variant_id": "lost_in_translation",
  "red_herring_ids": ["rh_junior_null_fix"],
  "revealed_fact_ids": ["fact_lit_ticket_calendar", "rh_junior_null_fix"],
  "pinned_fact_ids": ["fact_lit_ticket_calendar"],
  "report": { "what_happened": "...", "root_cause": "...", "immediate_fix": "...", "prevention": "..." }
}
```

- `revealed_fact_ids` may hold the variant's chain facts and the request's red herrings;
  `pinned_fact_ids` must be a subset of `revealed_fact_ids`. No duplicates.
- Each section holds at most `max_chars_per_section` from `game/report/report_form.json`
  (600), counted in code points like Godot. At least one section must have text.
- The backend looks up the root cause, chain facts, red herrings, fix space and blame data
  from `data/`. The report goes into the prompt with `&`, `<` and `>` escaped, each section
  in its own `<report_section>` block, after a `<case_truth>` block.

Success (`200`):

```json
{
  "ok": true,
  "grade": {
    "accuracy": 3, "honesty": 2, "fix_quality": 2, "prevention_quality": 1,
    "blamed_wrong_person": false, "hid_known_facts": false, "feedback": "..."
  }
}
```

Scores are whole numbers 0–3, flags are booleans, `feedback` is 1–600 characters. Any
other model output is `502 bad_model_output`; the game retries once, then falls back to
keyword scoring. Errors use the same envelope and codes as `/npc-reply`, with these
differences: `413 too_large` is a body over 16 KB; `400 bad_request` also covers an
all-blank report and a section over the limit; `400 unknown_id` also covers a fact of
another variant, a pinned fact that was not revealed, a red herring that was not drawn,
and duplicates; `504 timeout` uses `GRADER_TIMEOUT_MS`.

Each request makes at most one model call: `max_tokens` 600, thinking off, no retry. The log line (`grade-report method= status= error= ms=`) never holds report
text, feedback, the prompt or the key. `claude-sonnet-5-5` rejects `temperature` (so the
API default is used) and turns thinking off with `thinking: {"type": "between_tools"}`
instead of `disabled` (`GRADER_THINKING_OFF` in `src/grade/handler.ts`). Check both when
changing `GRADER_MODEL`: a rejected setting shows up as `provider_error` in the live check.

## Environment variables

These are listed in the repo's `.env.example`.

| Variable | Default | Notes |
|---|---|---|
| `ANTHROPIC_API_KEY` | empty | Secret. Only in `backend/.env` locally and in Vercel env vars. |
| `NPC_MODEL` | `claude-haiku-5-5` | |
| `NPC_PROMPT_VERSION` | `v1` | Folder in `prompts/npc-reply/`. |
| `ALLOWED_ORIGINS` | empty (blocks everything) | Comma-separated, e.g. `http://localhost:8060`. |
| `MODEL_TIMEOUT_MS` | `7000` | NPC replies. |
| `GRADER_MODEL` | `claude-sonnet-5-5` | Stronger than the NPC model. |
| `GRADER_PROMPT_VERSION` | `v1` | Folder in `prompts/grader/`. |
| `GRADER_TIMEOUT_MS` | `20000` | Below the game's 25 s grade timeout and the 30 s `maxDuration`. |

## Game data copy

Vercel deploys `backend/` as its root, so the function reads copies in `data/` of:
- `game/dialogue/dialogue_offline.json`;
- `game/case/templates/*.json`;
- `game/report/report_form.json` (the per-section limit);
- `prompts/npc-reply/` and `prompts/grader/`.

After changing any of them, run:

```bash
npm run sync-data
```

`npm test` fails, naming the file, when a copy is out of date.

## Local run

```bash
cd backend
npm install
npm test                 # offline, fake model, no key needed
npm run typecheck
```

Live prompt checks: put your key in `backend/.env` (never commit it), then run:

```bash
npm run prompt-test             # NPC replies, prompts/npc-reply/<version>/tests/
npm run prompt-test -- grader   # grader, prompts/grader/<version>/tests/
```

Each case runs 3 times. The NPC check prints the pass rate per case, the fallback rate and
whether the threshold is met. The grader check prints the scores, flags and feedback of
each run, the pass count per case, the `bad_model_output` rate and whether the thresholds
are met (cases that test an ending flag must pass 3 of 3). Without a key, both exit with
code 2 and send nothing.

Local endpoint with `vercel dev` (reads `backend/.env`):

```bash
vercel dev --listen 3000
curl -i -X POST http://localhost:3000/npc-reply \
  -H "Origin: http://localhost:8060" -H "Content-Type: application/json" \
  -d '{"template_id":"wrong_delivery","npc_id":"linh","attitude":"honest","question_id":"linh_release_work","fact_id":null,"history":[]}'
```

Without the `Origin` header the answer is `403`, as it is for any script.

```bash
curl -i -X POST http://localhost:3000/grade-report \
  -H "Origin: http://localhost:8060" -H "Content-Type: application/json" \
  -d '{"template_id":"wrong_delivery","variant_id":"lost_in_translation","red_herring_ids":[],"revealed_fact_ids":["fact_lit_unconfirmed_note"],"pinned_fact_ids":["fact_lit_unconfirmed_note"],"report":{"what_happened":"The export used calendar month.","root_cause":"Nobody confirmed the translation of 締め with the client.","immediate_fix":"Regroup by the closing period and re-deliver.","prevention":"Unconfirmed translations block their ticket."}}'
```

## Deploy (Harry)

1. Vercel project `offshore-crisis-backend` (done), connected to this GitHub repo with
   **Root Directory `backend`** and Node 24. Deploys are automatic:
   - every push to a PR branch that changes `backend/` gets a **preview** deployment
     (preview has no API key, so model calls answer `503 not_configured`);
   - a merge to `main` that changes `backend/` deploys **production**;
   - pushes that do not touch `backend/` are skipped.
   Do not use `vercel deploy` from `backend/` any more; with the Root Directory set, the
   CLI expects to run from the repo root. `backend/.gitignore` keeps `.vercel/` and
   `.env.local` out of git. The Hobby plan allows 3 custom firewall rules but only one
   rate-limit rule (a second one fails with 402).
2. Set the environment variables above in the Vercel dashboard. The API key lives only
   there. `backend/data/` is committed; there is no build step that syncs it.
3. **Vercel Firewall rate limit** (done): one rule, "Rate limit backend", **30 requests per
   minute per IP**, shared by `/npc-reply`, `/grade-report` and their `/api/...` paths.
   The Hobby plan allows only one rate-limit rule, so the grader shares the NPC limit
   (Harry's decision). On a Pro plan, split it and give `/grade-report` 5 per minute.
4. Set a monthly **spend limit** in the Anthropic console (done).
5. Deploy, then run the curl checks above against the production URL with an allowed
   `Origin` (done 2026-12-01: both endpoints `200`, foreign or missing `Origin` `403`).

**Deploy gate:** passed on 2026-12-01 (steps 3 and 4 confirmed). The `enable-ai-backend`
change put the production URLs into the game. To turn the AI off again, set `backend_url`
and `grade_url` to `""` in `game/ai/ai_config.tres`.
