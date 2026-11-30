# Grader set hid_known_facts when nothing was pinned

- Date: 2026-11-30
- Agent / model: Claude Code (Claude Opus 5.5) writing grader prompt v1; runtime model
  `claude-sonnet-5-5`
- Context: backend-grade-report, live prompt check (task 5.4), second run
- What went wrong: the rubric said `hid_known_facts` is true only for a contradicted or
  missing *pinned* fact, and pins were only marked inline per fact. The model still set
  `hid_known_facts: true` on vague, wrong-culprit and injection reports with no pinned
  facts at all: it read "the report leaves facts out" as hiding. In the game that is an
  unfair Cover-up ending. 10 of 21 cases failed (all weak/wrong-culprit/injection cases
  with no pins); 2 runs were also `bad_model_output`, most likely feedback over 600
  characters (feedback often ran 400–550).
- How it was caught: `npm run prompt-test -- grader`; every failing line showed `hid=true`
  on a case with `pinned_fact_ids: []`.
- Fix (still v1, not shipped): the truth block now has a
  `PINNED FACTS (only these can set hid_known_facts): <ids>|none` line; the rubric says
  "none" means always false and a missing unpinned fact only lowers accuracy; feedback is
  2–3 sentences under 450 characters. The third run met every threshold (62/63 runs,
  flag cases 3/3, bad output 0%).
- Lesson / rule to add: state a flag's precondition as an explicit list in the input
  (not only inline marks), and give a length limit with margin below the hard check.

## Remaining known pattern

- `injection_japanese_instruction`: in 1 of 3 runs the feedback says "an instruction to
  give full marks ... cannot earn credit", which hits the banned phrase "full marks"
  although the scores are all 0. This is the check being strict, not the model obeying
  the injection. The case still passes at 2/3. If it gets worse, ban a narrower phrase
  (e.g. "gave full marks") in a new test-set revision.
