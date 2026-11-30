# Notes

Owner: Claude Code

## Devlog — 2026-11-30 (proposal)

- Proposed per-variant `blame` data (`not_to_blame`, `not_sole_blame`, `responsible`) and red herring `implicates`, so Wrong Culprit comes from case truth, not the model's guess (issue #39).
- Red herring people are written in data, not derived: Linh holds a red herring but fairly shares the cause in `chat_only_change`.
- Shipped values for the three variants are in design.md (Decision 6) for PO review; PR #37 waits for this change.

## Devlog — 2026-11-30 (revision after PR #40 review)

- Added `may_blame` and the rule that every NPC sits in exactly one blame list per variant, so no unlisted person is left to the model's guess.
- PO decision: Linh joins `not_sole_blame` in `lost_in_translation`; the rest of the table is approved; `polite_yes` `responsible` split into two lines.
- `implicates` on a chain fact is refused; notes on "mentioning is not blaming" and "player owning the miss" handed to PR #37.

## Devlog — 2026-11-30 (implementation)

- Loader now refuses broken blame data (10 new fixtures, test-first); `CaseTemplate` exposes the three blame lists, `responsible` and red herring `implicates`.
- Shipped Wrong Delivery data uses the approved table; GUT 441/441, backend 100/100 after `sync-data`, web export clean.
- GDD §5/§10/§11 now say Wrong Culprit is judged against case blame data; next is Antigravity QA, then PR #37 reads the fields.

## Devlog — 2026-11-30 (archive)

- Antigravity QA passed (17/17 scenarios, no bugs); report in `playtest/qa-case-blame-data.md`.
- Synced the `case-generation` delta into the main spec (3 added, 2 modified requirements) and archived the change.
- Next: merge PR #40, then PR #37 copies the blame fields into its grader rubric.
