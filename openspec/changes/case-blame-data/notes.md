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
