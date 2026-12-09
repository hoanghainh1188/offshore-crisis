# Tasks

## 1. Dialogue Content Test

- [x] 1.1 Add a GUT content test in `game/tests/unit/test_dialogue_content.gd` that walks every question's fact holders in `game/case/templates/wrong_delivery.json` and flags any `honest` `not_held` answer that names a source when `other_holders` is not exclusively that source (including a negative check proving a misleading single-source pointer is caught).

## 2. Dialogue Content & Sync

- [x] 2.1 Audit `game/dialogue/dialogue_offline.json` against the new test, fix any `honest` `not_held` line that violates the rule (and copy to `backend/data/game/dialogue/dialogue_offline.json` if modified), and verify `godot --headless --path game -s addons/gut/gut_cmdln.gd` and `npm test` in `backend/` both pass.
