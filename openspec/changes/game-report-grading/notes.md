# Notes — game-report-grading

## 2026-11-29 — Proposal

- Part 2 of issue #11; implement only after `backend-grade-report` is merged.
- PO decision: stored `hid_known_facts` = grader value OR code check (pinned chain fact not mentioned); retry once except on 4xx; keyword fallback from `game/report/grade_keywords.json`.
- `openspec validate --strict` passes; waiting for Harry's approval.
