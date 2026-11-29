# Notes — backend-grade-report

## 2026-11-29 — Proposal

- Split issue #11 per PO decision: this change is the server side (`/grade-report`, grader prompt v1, test set); `game-report-grading` is the game side.
- Request is truth ids (`variant_id`, `red_herring_ids`, revealed/pinned ids) plus the four report sections as the only free text; sections are escaped and wrapped as untrusted data.
- `openspec validate --strict` passes; waiting for Harry's approval before `/opsx:apply`.
