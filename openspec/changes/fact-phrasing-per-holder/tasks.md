# Tasks

## 1. Case Template Model and Validation

- [ ] 1.1 Add `artifact_text: Dictionary[StringName, String] = {}` and `text_for_artifact(type: StringName) -> String` (falling back to `text`) to `CaseTemplate.Fact` in `game/case/case_template.gd`.
- [ ] 1.2 Validate and load optional `artifact_text` on facts in `game/case/case_template_loader.gd` (must be a dictionary mapping allowed artifact types present in that fact's `holders` to non-empty strings; fail naming `fact_id` and the offending key on error) and verify with GUT unit tests covering valid, missing, unknown-key, unheld-artifact, and empty-string cases.

## 2. Artifact Document Rendering

- [ ] 2.1 Update `ArtifactDocument.build()` in `game/artifacts/artifact_document.gd` to insert `fact.text_for_artifact(type)` instead of `fact.text` while keeping `doc.fact_ids` and RNG draw order unchanged, and verify with GUT unit tests checking per-artifact phrasing, fallback to shared `text`, and unchanged `fact_ids` / reveal deduplication.

## 3. Shipped Template Data and Sync

- [ ] 3.1 Add `artifact_text.git_log` commit-line phrasing (with no ticket ID) to `fact_coc_no_ticket` in `game/case/templates/wrong_delivery.json` (and review any other `artifact_text` candidates in the template), copy the updated file to `backend/data/game/case/templates/wrong_delivery.json`, and verify both `godot --headless --path game -s addons/gut/gut_cmdln.gd` and `npm test` in `backend/` pass.

## 4. Web Build Verification

- [ ] 4.1 Export the Web preset headless (`godot --headless --path game --export-release "Web" ../build/web/index.html`) and verify no errors and that Git log / clue board / reveal behavior matches the acceptance criteria.
