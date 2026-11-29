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
