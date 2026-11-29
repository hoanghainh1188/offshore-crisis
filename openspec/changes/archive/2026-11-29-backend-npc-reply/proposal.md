# Proposal

Owner: Claude Code

## Why

Every NPC answer today is a fixed pre-written line, so NPCs repeat themselves word for word
across runs. GDD §7 and §13 plan an AI "voice" on top of the game-owned truth. The offline
content is now complete for all five NPCs, so every question has a curated line the AI can
rephrase and the game can fall back to.

This change builds only the server side: the backend endpoint and the versioned prompt. The
game client (`AIClient`, waiting state, budget, fallback) is a separate follow-up change,
`game-ai-client`, proposed after this one is merged, because it depends on this contract.
`main` stays playable: nothing in the game calls the backend yet.

## What Changes

- **New `backend/` service on Vercel** (Node + TypeScript) with one endpoint,
  `POST /npc-reply`.
- **The request holds ids, never free text.** The body is
  `{ template_id, npc_id, attitude, question_id, fact_id | null, history }`, where
  `history` is a short list of earlier `{ question_id, fact_id | null }` pairs with the same
  NPC. The backend looks up the NPC name and role, the question text, the fact text and the
  pre-written `base_line` from its own copy of the game data. Client text never reaches the
  prompt, so the endpoint can only answer questions that exist in the game.
- **The model rephrases, it does not invent.** The prompt gets `base_line` (the
  pre-written answer for this NPC, attitude, and holds / not-held) and may only rephrase
  it in the NPC's attitude, adding no new holders, names, dates or numbers.
- **Strict checks before and after the model call.**
  - Before: unknown ids, a `fact_id` that is not the question's fact, an attitude outside
    the NPC's pool, too much history, an oversized body, or a missing or unlisted `Origin`
    header are rejected with no model call.
  - After: the reply must be JSON with `line` and `revealed_fact_ids`, and the tags must
    equal the expected reveal (`[fact_id]` or `[]`). Anything else is a `502
    bad_model_output`.
- **The `tone` field is dropped.** The game has no use for it.
- **API keys only in Vercel environment variables.** `.env.example` lists every backend
  variable with empty or safe values.
- **A test keeps the backend data copy in sync with `game/`.** `npm run sync-data` copies
  the dialogue and case template files into `backend/data/`, and `npm test` fails when the
  copy differs from the game files.
- **Versioned prompt** in `prompts/npc-reply/v1/` with a test set covering the five
  attitudes, holds and not-held, and "no new information" checks. An offline check runs in
  `npm test`. A live check runs each case 3 times against the real model, applies a pass
  threshold, and reports the fallback rate. Failures are logged in `ai-failures/`.
- **GDD §7 and §13** are updated to the id-based request and the response without `tone`.

Out of scope:
- The whole game side, which moves to `game-ai-client`: `AIClient`, the reply validator,
  the two-step ask, the panel waiting state, clock pause, per-run budget, timeout and
  fallback.
- `POST /grade-report`, free-text questions, streaming, persistent rate-limit storage.
- Deploying to Vercel. Harry does the account, env vars, rate-limit rule and spend limit,
  and the tasks list the steps.

## Capabilities

### New Capabilities

- `ai-backend`: the server-side AI proxy, covering:
  - the id-based contract for `POST /npc-reply`;
  - lookups from the backend data copy and the sync check;
  - input and output validation, origin rules, size and token limits;
  - the error envelope and secret handling;
  - the versioned prompt with its test set.
  It will later also own `/grade-report`.

### Modified Capabilities

None. `npc-dialogue` behaviour is unchanged until `game-ai-client` wires the game to the
backend.

## Impact

- New: `backend/` (`package.json`, `tsconfig.json`, `vercel.json`, `api/npc-reply.ts`,
  `src/*.ts`, `data/*.json`, `scripts/sync-data.ts`, `scripts/prompt-test.ts`,
  `test/*.test.ts`), `prompts/npc-reply/v1/` (`system.md`, `schema.json`,
  `tests/cases.json`), `prompts/npc-reply/README.md`.
- Docs and config: `.env.example`, `backend/README.md`, `docs/gdd.md` (§7, §13).
- Game: no changes.
- Dependencies (backend only): `@anthropic-ai/sdk`, `zod`, `vitest`, `typescript`.
