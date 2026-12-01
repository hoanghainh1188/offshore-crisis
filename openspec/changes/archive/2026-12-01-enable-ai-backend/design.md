# Design

## Context

- `GameState.ai_config` preloads `res://ai/ai_config.tres`. `DialoguePanel` reads
  `backend_url` and `ReportGrader` reads `grade_url`; an empty URL means "never call".
- Several tests use the real `GameState.ai_config` without overriding it
  (`test_asking`, `test_dialogue_panel`, `test_run_flow`, `test_run_clue_board`,
  `test_report_form`, `test_game_state_report`, `test_run_viewer`, ...). With the URLs set,
  they would send real HTTP requests from GUT, locally and in CI.
- Headless Godot sends no `Origin` header, so production would answer `403` at once and no
  model call would run. The tests would still depend on the network, eat into the shared
  30 requests/minute/IP rate limit, and log `http_403:forbidden_origin` fallbacks.
- Production check on 2026-12-01: `/grade-report` and `/npc-reply` answer `200` for an
  allowed origin (about 3 s each) and `403` for a foreign or missing origin.

## Goals / Non-Goals

**Goals:**
- The shipped web build uses the production backend for NPC replies and grading.
- The GUT suite never reaches the network, without editing each test file.

**Non-Goals:**
- Adding the itch.io origin to `ALLOWED_ORIGINS` (part of `itch-release`, #14).
- A build-time or per-platform URL switch (for example no URL on native builds).
- Changing timeouts, call budgets or any backend code.

## Decisions

### D1: URLs live in the shipped `.tres`, not in an env var or export preset
The game is a static web build; there is no runtime environment to read. The address is
public by design (the client must know it); protection is the `Origin` check, the ids-only
request shape, the rate limit and the spend limit. Keeping it in `ai_config.tres` matches
how the setting was built and keeps rollback to one line (`""`).

### D2: One GUT pre-run script keeps tests offline
`game/.gutconfig.json` gets `"pre_run_script": "res://tests/gut_pre_run.gd"`. The script
sets `GameState.ai_config` to a duplicate of the shipped config with `backend_url` and
`grade_url` empty. Tests that save and restore `GameState.ai_config` restore this offline
copy. CI runs `gut_cmdln.gd`, which reads `.gutconfig.json`, so it is covered too.
Alternative considered: an `OS.has_feature("editor")` check or a `--offline` user arg in
`GameState`. Rejected: it adds test-only branches to game code. Editing every test file was
rejected as easy to forget in new tests.

### D3: Shipped-config tests check shape, not just equality
`test_ai_config.gd` checks the exact URLs (the spec names them) and also that both use
`https://`, share one host and end in `/npc-reply` and `/grade-report`, so a typo in one URL
fails with a clear message. A new test checks that `GameState.ai_config` has empty URLs
during the suite, so the pre-run script cannot be dropped silently.

## Risks / Trade-offs

- **Cost of every web run** → up to 40 NPC calls and 2 grade calls per run; capped by the
  per-run budget, the rate limit and the Anthropic spend limit Harry set.
- **itch.io build falls back until #14** → the itch origin is not in `ALLOWED_ORIGINS` yet,
  so a build uploaded there gets `403` and uses offline content. Visible in the console as
  `reason=http_403:forbidden_origin`; fixed in `itch-release`.
- **Editor and native runs now try the backend** → they get `403` quickly and fall back;
  same text as today, plus one `[ai] fallback` log line per question.
- **Someone runs GUT without `.gutconfig.json`** (for example `-gconfig=`) → the pre-run
  script does not load and tests may reach production. The documented commands (CLAUDE.md,
  CI) use the config; when running one script, pass `-gpre_run_script=res://tests/gut_pre_run.gd`.
