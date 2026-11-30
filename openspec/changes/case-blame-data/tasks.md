# Tasks

## 1. Loader tests first (RED)

- [ ] 1.1 Add a `blame` object to `game/tests/fixtures/case/valid_minimal.json` and to every
  other fixture that should fail for its own reason only; extend
  `test_valid_minimal_template_loads_into_typed_objects` to assert the typed
  `not_to_blame`, `not_sole_blame`, `may_blame`, `responsible` and red herring `implicates`
  values (the minimal fixture classifies every NPC, with at least one in `may_blame`).
  Verify: the test fails on the current loader.
- [ ] 1.2 Add broken fixtures and tests in `test_case_template_loader.gd`: variant without
  `blame`, empty `not_to_blame`, empty `responsible`, unknown NPC in `not_to_blame`,
  unknown NPC in `may_blame`, NPC left out of all three lists, same NPC in two lists
  (`not_to_blame` + `may_blame`), repeated id in one list, unknown NPC in a red herring's
  `implicates`, `implicates` on a chain fact. Each asserts the error names the file and the
  variant / fact id (and the NPC id or `implicates` where the spec says so). Verify: the
  new tests fail.

## 2. Loader and typed template (GREEN)

- [ ] 2.1 Add `not_to_blame`, `not_sole_blame`, `may_blame`, `responsible` to `CaseTemplate.Variant` and
  `implicates` to `CaseTemplate.Fact` (static typing, short "why" comments).
- [ ] 2.2 Implement blame validation and `implicates` validation in `CaseTemplateLoader`
  and build the new fields in `_build`. Verify: all tests from group 1 pass headless
  (`godot --headless --path game -s addons/gut/gut_cmdln.gd`).

## 3. Shipped data

- [ ] 3.1 Add the `blame` objects and red herring `implicates` from design.md (Decision 6)
  to `game/case/templates/wrong_delivery.json`.
- [ ] 3.2 Extend `test_wrong_delivery_template.gd`: every variant has non-empty
  `not_to_blame` and `responsible` and classifies all five NPCs exactly once; `minh` is
  not to blame in `chat_only_change`; `hana` and `linh` are in `not_sole_blame` for
  `lost_in_translation`; `polite_yes` has two `responsible` lines; `rh_junior_null_fix`
  implicates `minh`. Verify: full GUT suite passes headless.

## 4. Backend copy

- [ ] 4.1 Run `npm run sync-data` in `backend/` and commit the updated copy. Verify:
  `npm test` and `npm run typecheck` pass.

## 5. Docs

- [ ] 5.1 Update `docs/gdd.md`: §5 mentions per-variant blame data; §10 rubric note says
  `blamed_wrong_person` is judged against the three blame lists and red herring
  `implicates`, and that mentioning a person or the player owning the miss is not blame; §11 Wrong Culprit condition references that data. Verify: diff review.

## 6. Verification

- [ ] 6.1 `openspec validate case-blame-data --strict` passes, the web build exports with
  no errors (`godot --headless --path game --export-release "Web" ../build/web/index.html`),
  and a run starts and reaches the report screen as before (Godot MCP).

## Workflow follow-up

- Antigravity QA against the acceptance criteria, then archive and merge into `main`.
- Then PR #37 (`backend-grade-report`) uses the new fields in its rubric.
