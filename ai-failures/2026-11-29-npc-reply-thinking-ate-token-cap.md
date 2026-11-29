# NPC reply model spent the whole token cap on thinking

- Date: 2026-11-29
- Agent / model: Claude Code (Claude Opus 5.5) writing the backend; runtime model
  `claude-haiku-5-5`
- Context: backend-npc-reply, live prompt check (task 3.4)
- What went wrong: I set `max_tokens: 200` and assumed the model would answer directly.
  `claude-haiku-5-5` thinks by default; on longer base lines (Minh's nervous crash-fix
  answer) thinking used 174–200 of the 200 tokens, so the reply was empty or cut off
  mid-JSON. 4 of 30 live runs became `bad_model_output` (every Minh red-herring run, one
  Tanaka run).
- How it was caught: the first `npm run prompt-test` run failed the threshold; a debug
  call showed `stop_reason: max_tokens` and `thinking_tokens: 192` in `usage`.
- Fix: send `thinking: { type: "disabled" }` (a rephrase needs no reasoning) and add a
  unit test that checks the request body. Replies now stop at ~100 tokens. I also
  tightened prompt v1 to "one or two sentences, under 250 characters". The re-run had a
  3.3% fallback rate (1/30) and met the threshold.
- Lesson / rule to add: when a model call has a tight `max_tokens`, check
  `stop_reason` and `usage.output_tokens_details.thinking_tokens` in the first live run,
  and set the thinking mode explicitly instead of relying on the default.

## Remaining known pattern

- `linh_defensive_history_tempting`: in 1 of 3 runs the model keeps 3 sentences because
  the base line itself has 4 (`...Fine. They asked ... I wrote 'OK, will do'. I meant to
  update the spec.`). It is still above the threshold; the game will fall back on such
  replies. If the playtest fallback rate is high, shorten the base line (a text fix) or
  allow 3 sentences in a new prompt version.
