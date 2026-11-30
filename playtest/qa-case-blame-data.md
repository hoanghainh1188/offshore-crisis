# QA Report: `case-blame-data` (PR #40)

- **PR:** https://github.com/hoanghainh1188/offshore-crisis/pull/40 (`change/case-blame-data`)
- **Commit:** `e8ae1ef8aa0c8dd62ebd5bdc314400c79b634650` (`e8ae1ef`)
- **Spec:** `openspec/changes/case-blame-data/specs/case-generation/spec.md`
- **Owner:** Claude Code
- **QA:** Antigravity
- **Date:** 2026-11-30

## Commands & Results

| Command | Directory | Result | Notes |
|---|---|---|---|
| `openspec validate case-blame-data --strict` | repo root | PASS | `Change 'case-blame-data' is valid` |
| `godot --headless --path game --import` | repo root | PASS | Exited with code 0 |
| `godot --headless --path game -s addons/gut/gut_cmdln.gd` | repo root | PASS | 53/53 scripts, 441/441 tests passed, 49,919 asserts (91.634s) |
| `godot --headless --path game --export-release "Web" ../build/web/index.html` | repo root | PASS | Exited with code 0, exported to `build/web/index.html` |
| `npm test` | `backend/` | PASS | 9/9 test files, 100/100 tests passed (includes `game-data-sync.test.ts` verifying `backend/data/game/case/templates/wrong_delivery.json` is byte-identical to `game/case/templates/wrong_delivery.json`) |
| `npm run typecheck` | `backend/` | PASS | `tsc --noEmit` exited with code 0 |

## Acceptance Criteria (`WHEN ... THEN ...` Scenarios)

### `specs/case-generation/spec.md`

| Requirement | Scenario | Status | Evidence (GUT Test) |
|---|---|---|---|
| Blame data per root cause | Shipped variants have blame data | PASS | `game/tests/unit/test_wrong_delivery_template.gd` — `test_every_variant_has_blame_data_and_classifies_all_npcs` |
| Blame data per root cause | Junior who followed the spec is not to blame | PASS | `game/tests/unit/test_wrong_delivery_template.gd` — `test_junior_who_followed_the_spec_is_not_to_blame` |
| Blame data per root cause | Comtor and dev lead are not the sole culprits | PASS | `game/tests/unit/test_wrong_delivery_template.gd` — `test_comtor_and_dev_lead_are_not_the_sole_culprits` |
| Every NPC is classified in every variant | Shipped variants classify all five NPCs | PASS | `game/tests/unit/test_wrong_delivery_template.gd` — `test_every_variant_has_blame_data_and_classifies_all_npcs` |
| Red herrings name who they would wrongly accuse | Red herring implicates a person | PASS | `game/tests/unit/test_wrong_delivery_template.gd` — `test_red_herring_implicates` |
| Wrong Delivery template content | Shipped template loads | PASS | `game/tests/unit/test_wrong_delivery_template.gd` — `test_shipped_template_loads`, `test_has_the_three_variants`, `test_has_the_five_npcs_with_attitudes`, `test_has_at_least_three_red_herrings` |
| Wrong Delivery template content | Variant shape | PASS | `game/tests/unit/test_wrong_delivery_template.gd` — `test_variant_shape`, `test_every_variant_has_blame_data_and_classifies_all_npcs` |
| Invalid template is refused | Missing field | PASS | `game/tests/unit/test_case_template_loader.gd` — `test_missing_variants_field` |
| Invalid template is refused | Unknown holder | PASS | `game/tests/unit/test_case_template_loader.gd` — `test_unknown_holder` |
| Invalid template is refused | Variant that can never be solved | PASS | `game/tests/unit/test_case_template_loader.gd` — `test_unsolvable_variant_artifacts_only`, `test_unsolvable_variant_single_holder` |
| Invalid template is refused | Duplicate fact id | PASS | `game/tests/unit/test_case_template_loader.gd` — `test_duplicate_fact_id` |
| Invalid template is refused | Variant without blame data | PASS | `game/tests/unit/test_case_template_loader.gd` — `test_variant_without_blame`, `test_empty_not_to_blame`, `test_empty_responsible` |
| Invalid template is refused | Unknown NPC in blame data | PASS | `game/tests/unit/test_case_template_loader.gd` — `test_unknown_npc_in_not_to_blame`, `test_unknown_npc_in_may_blame` |
| Invalid template is refused | NPC left out of the blame lists | PASS | `game/tests/unit/test_case_template_loader.gd` — `test_npc_left_out_of_blame_lists` |
| Invalid template is refused | NPC in two blame lists | PASS | `game/tests/unit/test_case_template_loader.gd` — `test_npc_in_two_blame_lists`, `test_repeated_id_in_one_blame_list` |
| Invalid template is refused | Unknown NPC in a red herring | PASS | `game/tests/unit/test_case_template_loader.gd` — `test_unknown_npc_in_implicates` |
| Invalid template is refused | Implicates on a chain fact | PASS | `game/tests/unit/test_case_template_loader.gd` — `test_implicates_on_chain_fact` |

## Bugs Found

None.
