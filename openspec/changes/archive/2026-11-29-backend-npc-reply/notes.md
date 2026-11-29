# Notes — backend-npc-reply

## 2026-11-29 — Proposal

- Created `backend-npc-reply` (owner: Claude Code): proposal, three spec deltas (`ai-backend`, `npc-ai-reply`, modified `npc-dialogue`), design and tasks; `openspec validate --strict` passes.
- Key decision (D1): the game decides the reveal; an AI line is used only when its kept fact tags equal the expected reveal, otherwise the pre-written line is shown.
- Proposal opened as a PR for Harry's review; implementation (`/opsx:apply`) waits for approval and will land on the same branch.

## 2026-11-29 — Revision after PR #31 review

- Split per PO decision: this change is now backend + prompt only (`ai-backend` spec). The
  `npc-ai-reply` and `npc-dialogue` deltas were removed; their first draft is in commit
  `9f39dd3` for reuse.
- Request is now ids only (`template_id`, `npc_id`, `attitude`, `question_id`, `fact_id`,
  `history` of id pairs). The backend looks up text and `base_line` from `backend/data/`
  (copy of game data, guarded by a sync test). A request with no `Origin` header gets 403.
- Reply tags must equal the expected reveal or the backend returns `bad_model_output`;
  `tone` dropped. Prompt tests use 5 attitudes, "no new information" checks, and 3 live
  runs per case with a pass threshold and fallback rate.

### Moved to `game-ai-client` (propose after this change is merged)

- `AIClient` autoload stays transport-only (no `RunClock` access); `GameState` or the
  panel pauses/resumes `ai_wait`, using signals (AGENTS.md §10).
- Game validator: fall back whenever the reply has any tag outside the slice or misses the
  expected reveal (no "drop the id and show the line").
- Two-step ask (`begin_ask`/`finish_ask`), panel waiting state, Esc during wait, stale
  reply dropped, re-ask shows the first shown line.
- Per-run budget (40), 8 s timeout, fallback log line `[ai] fallback <npc> <question>
  reason=<code>`.
- Request builder sends ids only, matching `ai-backend`; history as `{question_id,
  fact_id}` pairs of questions already asked with this NPC (max 3).
- Deploy gate: ship `backend_url` empty; set it only after the Vercel rate-limit rule and
  the Anthropic spend limit are confirmed.
- `npc-dialogue` modification: AI phrasing allowed, reveal still from the Truth Sheet;
  clock paused while an AI reply is pending.

## 2026-11-29 — Implementation

- Built `backend/`:
  - `api/npc-reply.ts`, a Web-standard `fetch` handler;
  - logic in `src/`: validation, game data, prompt build, reply check, model client,
    CORS, prompt checks;
  - `scripts/sync-data.ts` and `scripts/prompt-test.ts`;
  - 93 vitest tests.
- Also wrote prompt v1 (`prompts/npc-reply/v1/`, 10 cases), `.env.example`,
  `backend/README.md`, and updated GDD §7/§13.
- Small additions beyond the tasks, for review:
  - `sync-data` also copies `prompts/npc-reply/`, because Vercel cannot read
    `../prompts` either;
  - the sync test also fails on stale copies;
  - the model call sends `thinking: { type: "disabled" }`, structured output with
    `schema.json`, and `maxRetries: 0`;
  - the timeout returns HTTP 504 `timeout`.
- Live prompt check, `claude-haiku-5-5`, prompt v1, 3 runs per case:
  - first run: threshold not met. Thinking used up the 200-token cap (see
    `ai-failures/2026-11-29-npc-reply-thinking-ate-token-cap.md`);
  - after disabling thinking and tightening the length rule: all cases 100% except
    `linh_defensive_history_tempting` (67%, 3 sentences from a 4-sentence base line);
  - fallback rate 3.3% (1/30); threshold MET.
- Verification:
  - `npm test` 93/93, `tsc --noEmit` clean, `openspec validate --strict` valid;
  - GUT 308/308 (`game/` unchanged);
  - local call of the real entry: 200 (real model) / 403 (no `Origin`) / 400 (extra text
    field), and the log lines held no body, prompt or key.
- Not verified here: `vercel dev`, which needs the Vercel project link that Harry
  creates. Data path resolution inside the Vercel bundle (`includeFiles: data/**`) is
  checked by the deploy step's curl call.
- Code review (task 4.3, read-only review agent, security focus): no CRITICAL or HIGH
  findings. Fixed:
  - the attitude-pool test could not fail; it now uses a narrowed data copy, and a
    mutation check confirms it fails without the pool check;
  - `provider_error` logs now carry the provider's HTTP status and error class;
  - startup failures log their cause;
  - every response sends `Cache-Control: no-store` and `Vary: Origin`;
  - added a test for a declared `Content-Length` over 2 KB.
  Accepted, with no code change: Origin is not a cost control. The rate-limit rule and
  the spend limit stay a hard pre-deploy gate (README "Deploy gate"). The runtime checks
  tags and shape only; sentence, name and number checks run in the prompt tests. After
  the fixes: `npm test` 96/96, `tsc` clean, `openspec validate --strict` valid.

## 2026-11-29 — Implementation review fixes (PR #31)

- `checkReply` now also runs `max_sentences` (2), `no_new_names` and `no_new_numbers` at
  runtime; on failure the response is `bad_model_output`. This adds the spec requirement
  "Reply content adds no new information" and 4 tests.
- Shortened Linh's 4-sentence defensive `linh_client_changes` line to 2 sentences, keeping
  the same facts (logged in `playtest/tuning-log.md`), and re-synced `backend/data/`.
  7 other base lines have 3 sentences; the model compressed them in the live runs, so they
  are left as they are.
- design.md Risks: loose live threshold, the client-asserted `fact_id`, and history
  built from pre-written lines. Added a comment on the missing-`Content-Length` case in
  `handler.ts`.

- Re-run after the fixes: GUT 308/308, `npm test` 100/100, `tsc` clean; live prompt check
  (claude-haiku-5-5, 3 runs × 10 cases) all cases 100%, fallback rate 0.0% (0/30).

## Devlog — 2026-11-29 (QA and archive)

- Antigravity QA, round 1 (`playtest/qa-backend-npc-reply.md`): 30/31 scenarios PASS, no bugs.
- Live prompt check was not run by QA (no local key); covered by the 0/30 fallback run above.
- Synced `ai-backend` into `openspec/specs/` and archived. Round 2 (curl on Vercel) after deploy.
