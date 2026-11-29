# Backend

A small Node + TypeScript service on Vercel. It holds the model API key and gives the game
one endpoint, `POST /npc-reply`, which rephrases an NPC's pre-written line in the NPC's
attitude. `POST /grade-report` comes in a later change. See `docs/gdd.md` §7 and §13 and
the `ai-backend` spec.

The game does not call this service yet. That is the `game-ai-client` change.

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

## Environment variables

These are listed in the repo's `.env.example`.

| Variable | Default | Notes |
|---|---|---|
| `ANTHROPIC_API_KEY` | empty | Secret. Only in `backend/.env` locally and in Vercel env vars. |
| `NPC_MODEL` | `claude-haiku-5-5` | |
| `NPC_PROMPT_VERSION` | `v1` | Folder in `prompts/npc-reply/`. |
| `ALLOWED_ORIGINS` | empty (blocks everything) | Comma-separated, e.g. `http://localhost:8060`. |
| `MODEL_TIMEOUT_MS` | `7000` | |

## Game data copy

Vercel deploys `backend/` as its root, so the function reads copies in `data/` of:
- `game/dialogue/dialogue_offline.json`;
- `game/case/templates/*.json`;
- `prompts/npc-reply/`.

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

Live prompt check: put your key in `backend/.env` (never commit it), then run
`npm run prompt-test`. It runs each case in `prompts/npc-reply/<version>/tests/` 3 times
and prints the pass rate per case, the fallback rate and whether the threshold is met.

Local endpoint with `vercel dev` (reads `backend/.env`):

```bash
vercel dev --listen 3000
curl -i -X POST http://localhost:3000/npc-reply \
  -H "Origin: http://localhost:8060" -H "Content-Type: application/json" \
  -d '{"template_id":"wrong_delivery","npc_id":"linh","attitude":"honest","question_id":"linh_release_work","fact_id":null,"history":[]}'
```

Without the `Origin` header the answer is `403`, as it is for any script.

## Deploy (Harry)

1. Create a Vercel project with root directory `backend/`.
2. Set the environment variables above in the Vercel dashboard. The API key lives only
   there. `backend/data/` is committed; there is no build step that syncs it.
3. Add a **Vercel Firewall rate-limit rule** for `/npc-reply` (for example, per IP). Check
   first that the project's plan supports rate-limit rules.
4. Set a monthly **spend limit** in the Anthropic console.
5. Deploy, then run the curl check above against the production URL with an allowed
   `Origin`.

**Deploy gate:** do not put the backend URL into the game (`game-ai-client`) until steps 3
and 4 are confirmed.
