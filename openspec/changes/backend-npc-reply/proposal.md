# Proposal

Owner: Claude Code

## Why

Every NPC answer today is a fixed pre-written line, so NPCs repeat themselves word for word
across runs and cannot react to what the player already asked. GDD §7 and §13 plan an AI
"voice" on top of the game-owned truth. The offline content is now complete for all five
NPCs, so there is a safe fallback for every question, and we can add the first AI path
without risk to a playable `main`.

## What Changes

- **New `backend/` service on Vercel** (Node + TypeScript) with one endpoint,
  `POST /npc-reply`. It takes the NPC profile, attitude, question, the knowledge slice the
  game allows, and a short history. It returns `{ line, revealed_fact_ids, tone }` in a
  fixed response envelope. It validates input and output, caps sizes and tokens, allows
  only listed origins (CORS), and never returns provider error details.
- **API keys only in Vercel environment variables.** Nothing secret goes into the repo or
  the game build. `.env.example` lists the new variable names with empty values.
- **Versioned prompt** in `prompts/npc-reply/v1/` (system prompt + response schema) with a
  small test set (sample inputs + expected checks). An offline check runs in
  `npm test`; a live check against the real model runs by hand.
- **`AIClient` autoload** in the game (allowed by AGENTS.md §10). It sends one request per
  first-time question, with a timeout from data, and reports either a reply or a fallback
  reason.
- **The game still owns the truth.** It decides which fact a question may reveal (the
  existing `DialogueRules`). It sends the AI only that fact, never the root cause or other
  facts. It drops any `revealed_fact_ids` outside the slice. It falls back to the
  pre-written line when the AI reply does not match the game's expected reveal.
- **Clock pauses while waiting** for the AI (pause reason `ai_wait`). The in-game question
  cost is applied once, after the answer is shown, exactly as today.
- **Per-run call budget** from a data file (default 40 NPC calls, GDD §13). Over budget,
  the game uses the pre-written line without any network call.
- **Fallback on any failure**: no backend URL configured, network error, timeout, non-OK
  status, bad JSON, or invalid reply → pre-written line, same reveal, same time cost.
- **Same answer on re-ask**: the line shown the first time (AI or fallback) is stored for
  the run and shown again for free.

Out of scope: `POST /grade-report`, free-text questions, streaming replies, server-side
per-player accounts or persistent rate-limit storage, choosing a different model provider
at runtime, and deploying to Vercel (Harry does the account and env var setup; tasks list
the steps).

Size note: this is near the 4-hour limit. Tasks are grouped so the backend + prompt
(groups 1–3) and the game client (groups 4–6) can be split into two PRs if needed.

## Capabilities

### New Capabilities

- `ai-backend`: the server-side AI proxy — endpoint contract for `POST /npc-reply`, input
  and output validation, secret handling, origin and size limits, error envelope, and the
  versioned prompt with its test set. Will later also own `/grade-report`.
- `npc-ai-reply`: the game-side AI path for NPC answers — what the game sends (knowledge
  slice), how it validates the reply, clock pause while waiting, per-run call budget,
  fallback to pre-written lines, and the `AIClient` autoload.

### Modified Capabilities

- `npc-dialogue`: "Asking costs in-game time once" changes — the clock is paused while an
  AI reply is pending instead of always running in real time, and a re-ask shows the line
  that was shown the first time (which may be AI-phrased). "Answer follows the Truth Sheet
  and attitude" changes — the shown text may be an AI phrasing of the same answer, while
  the reveal stays decided by the Truth Sheet.

## Impact

- New: `backend/` (`package.json`, `tsconfig.json`, `vercel.json`, `api/npc-reply.ts`,
  `src/*.ts`, `test/*.test.ts`), `prompts/npc-reply/v1/` (`system.md`, `schema.json`,
  `tests/cases.json`, `README.md`).
- Game: new `game/ai/ai_client.gd` (autoload `AIClient`), `game/ai/ai_tuning.gd` +
  `ai_tuning.tres`, `game/ai/npc_reply_request.gd`, `game/ai/npc_reply_validator.gd`;
  changes to `game/game_state.gd`, `game/dialogue/dialogue_panel.gd`,
  `game/project.godot` (one `[autoload]` line only).
- Config and docs: `.env.example`, `backend/README.md`, `prompts/README.md`.
- Dependencies (backend only): `@anthropic-ai/sdk`, `zod`, `vitest`, `typescript`.
- Web build: needs the backend origin to allow the itch.io page origin (CORS).
