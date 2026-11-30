# Notes

Owner: Claude Code

## Devlog — 2026-11-30 (proposal)

- Proposed per-variant `blame` data (`not_to_blame`, `not_sole_blame`, `responsible`) and red herring `implicates`, so Wrong Culprit comes from case truth, not the model's guess (issue #39).
- Red herring people are written in data, not derived: Linh holds a red herring but fairly shares the cause in `chat_only_change`.
- Shipped values for the three variants are in design.md (Decision 6) for PO review; PR #37 waits for this change.
