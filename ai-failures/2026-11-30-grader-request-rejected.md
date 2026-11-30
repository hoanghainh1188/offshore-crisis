# Grader requests rejected by the model API (temperature and thinking mode)

- Date: 2026-11-30
- Agent / model: Claude Code (Claude Opus 5.5) writing the backend; runtime model
  `claude-sonnet-5-5`
- Context: backend-grade-report, live prompt check (task 5.4)
- What went wrong: I reused the NPC client settings and added `temperature: 0` for the
  grader. `claude-sonnet-5-5` rejects both: `temperature` is "Extra inputs are not
  permitted", and `thinking: { type: "disabled" }` must be `{ type: "between_tools" }`
  on this model. All 63 live runs failed with HTTP 400 (`provider_error`) before any
  grading.
- How it was caught: the first `npm run prompt-test -- grader` run; one debug call
  printed the API's error message.
- Fix: the grader sends no temperature (D4 already allowed the API default when 0 is
  rejected), and `AnthropicModelClient` takes the thinking-off mode per client
  (`GRADER_THINKING_OFF = "between_tools"`); NPC replies keep `disabled`. Unit tests
  check both request bodies.
- Lesson / rule to add: before the first live run with a new model, send one small
  request with the exact settings and read the error message; request options differ
  per model and fake-model tests cannot catch it.
