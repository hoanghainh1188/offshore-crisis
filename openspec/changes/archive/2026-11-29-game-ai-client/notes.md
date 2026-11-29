# Notes

## Devlog — 2026-11-29 (proposal)

- Proposed the game side of AI phrasing, moved out of `backend-npc-reply`.
- Reply check is strict: any extra or missing tag falls back (no silent drop).
- Ships with an empty `backend_url`; the real URL waits for the deploy gate.

## Devlog — 2026-11-29 (revision after PR #33 review)

- Native builds send no `Origin`: deferred to the PC-build change; task 4.3 uses the web export.
- Clue board key is ignored while a reply is pending (new `clue-board` delta, D8).
- Added: pure response mapping with tests, type checks, `unknown_error`, reset while waiting, stop rule.

## 2026-11-29 — Implementation

- `game/ai/`: `AIConfig` (+ `ai_config.tres`, `backend_url` empty), `NpcReplyRequest`,
  `NpcReplyCheck`, `NpcReplyResult.from_response`, `AITransport`, `HttpTransport`, and
  the `AIClient` autoload (one `[autoload]` line in `project.godot`, nothing else).
- `GameState`: `PendingAsk`, `begin_ask` / `finish_ask` (guarded by a run id), shown
  lines, `ai_calls_used`, `can_request_ai()`, `run_reset` signal. `ask_question` is now
  begin plus finish with the pre-written text.
- `DialogueRules`: `holds()` and `attitude_for()` made public, so the request and the
  shown answer share one rule.
- `DialoguePanel`: wait state (`…` in the answer label, no scene change needed), `ai_wait`
  pause on the clock it paused, reply check, fallback signal + log line, close / reset /
  `_exit_tree` handling. `ClueBoard.is_blocked` callable set by `OfficeRoom`.
- Tests: 54 new GUT tests (unit and integration) with `FakeTransport`; no network.

### Verification (task 4)

- GUT headless: 362/362 pass (308 before). Orphan warnings in `test_dialogue_panel`,
  `test_run_flow` and the new `test_dialogue_ai` come from the existing list rebuild
  (`remove_child` + `queue_free`); `main` shows the same counts.
- `openspec validate game-ai-client --strict`: valid. Web export: OK.
- 4.3 skipped: `backend/` has no `.vercel` link yet, so `vercel dev` cannot run. Do it
  with the web export at `localhost:8060` once Harry links the project.
- 4.4 code review: no CRITICAL/HIGH. Fixed the MEDIUM items (blank lines rejected,
  16 KB response cap, cancelled and timed-out requests aborted in the transport) and the
  LOW ones (waiting text cleared on reset, deterministic timeout test, `reset_run` test,
  resume the clock that was paused). Left: the UTF-16 vs code-point length difference
  (only causes an extra fallback).

## Devlog — 2026-11-29 (implementation)

- Built the game side of AI phrasing behind an empty `backend_url`; behaviour unchanged.
- Reveal and time cost are decided before any request and applied once, after the line.
- 362/362 GUT tests, web export OK; manual backend check waits for the Vercel link.

## Devlog — 2026-11-29 (QA and archive)

- Antigravity QA (`playtest/qa-game-ai-client.md`): 44/44 scenarios PASS, no bugs.
- Synced `npc-ai-reply` (new), `npc-dialogue` and `clue-board` into `openspec/specs/` and archived.
- Still open after deploy: task 4.3 check with `vercel dev` and the real `backend_url`.
