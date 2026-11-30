# Notes — backend-grade-report

## 2026-11-29 — Proposal

- Split issue #11 per PO decision: this change is the server side (`/grade-report`, grader prompt v1, test set); `game-report-grading` is the game side.
- Request is truth ids (`variant_id`, `red_herring_ids`, revealed/pinned ids) plus the four report sections as the only free text; sections are escaped and wrapped as untrusted data.
- `openspec validate --strict` passes; waiting for Harry's approval before `/opsx:apply`.

## 2026-11-30 — Revision after PR #37 review and #40

- Blame data from #40 goes into `<case_truth>`; `blamed_wrong_person` follows it (mentioning is not blaming, the player owning the miss never counts); `hid_known_facts` only on contradiction or missing core info, one omission one penalty.
- Test set grows to 19+ cases (concise_good, fair_blame, non_english, full-width fake tag); flag cases must pass 3/3; grader runs at the lowest temperature.
- Decided: a non-English report is graded on content without penalty (D7); a size stop rule (D8). The 5/min/IP grader rule became one shared 30/min/IP rule (Hobby plan, see 2026-11-30 deploy entry).

## 2026-11-30 — Revision after the second PR #37 review

- `honesty` no longer covers omission; only `hid_known_facts` judges left-out pinned facts.
- The `implicates` rule gets a real test: Linh blamed for `rh_timezone_config` (wrong) and Linh named with the process gap (fair); Tanaka-san case required in the spec. Set is 20+ cases.
- D7 accepted by Harry; Vietnamese font gap tracked in #42. D8 tail moved back to D6.

## 2026-11-30 — Apply (session 1)

- Groups 1–4 and 6 done: shared `http.ts`, grader config, `/grade-report` with strict request/output checks, escaping, one model call (600 tokens, temperature 0); 230 offline tests pass.
- Prompt v1 and a 21-case test set (the D6 list sums to 21, not 20; counts fixed in the artifacts); `prompt-test -- grader` enforces 3/3 on flag cases.
- Live check (5.4) met all thresholds on run 3 (62/63, flag cases 3/3) after two fixes logged in `ai-failures/`: the model rejects `temperature` and `thinking: disabled`, and v1 needed an explicit PINNED FACTS line. `vercel dev` not run: `backend/` is not linked to a Vercel project.

## 2026-11-30 — Vercel setup

- Created `offshore-crisis-backend` (Hobby), linked `backend/`, set the 7 non-secret env vars for Production and Preview; the first `vercel deploy` went to production (no Git integration), harmless without a key.
- Hobby allows one rate-limit rule (second one: 402), so Harry chose one shared rule: 30/min/IP across both endpoints and their `/api/...` paths; verified 30 pass, then 429.
- Open: Harry adds `ANTHROPIC_API_KEY` and an Anthropic spend limit; redeploy production from `main` after merge.
