# Proposal

## Why

Facts in a case template currently have a single `text` string used everywhere the fact appears, including inside artifacts with distinct formats such as the Git log. As a result, a prose conclusion like `"No ticket was created for the change, so Minh built the export from the original spec."` renders verbatim inside `git_log` (PR #23 review, issue #26), which breaks immersion because a git commit log cannot state conclusions about what happened outside the repository.

## What Changes

- Allow each fact (chain fact or red herring) in a case template to define optional per-artifact phrasing keyed by artifact type (`ticket`, `git_log`, `chat_log`, `spec_doc`, `meeting_notes`).
- Validate any per-artifact phrasing entries during template loading (must be an object mapping allowed artifact types that appear in the fact's `holders` or supported artifact types to non-empty one-line strings).
- Update artifact document generation (`ArtifactDocument.build`) to display the fact's phrasing for that artifact type when present, falling back to the shared `fact.text` when absent.
- Keep fact discovery, clue board pins, NPC dialogue, and report grading anchored on `fact.id` (and shared `fact.text` for truth/prompt context), so the same fact still counts once regardless of where it is found.
- Add per-artifact phrasing in `wrong_delivery.json` where the shared prose does not fit the artifact format (starting with `fact_coc_no_ticket` in `artifact:git_log`, formatted as a commit line with no ticket ID).

## Capabilities

### New Capabilities

<!-- None -->

### Modified Capabilities

- `case-generation`: Facts MAY carry optional per-artifact phrasing keyed by artifact type, and invalid phrasing maps are refused by template validation.
- `artifact-viewer`: Documents render a fact's per-artifact phrasing when defined for that document's artifact type, falling back to the shared fact text, without changing `fact_ids` or reveal behavior.

## Impact

- `game/case/case_template.gd`, `game/case/case_template_loader.gd`, and `game/case/templates/wrong_delivery.json`
- `game/artifacts/artifact_document.gd`
- `backend/data/game/case/templates/wrong_delivery.json` (kept in sync with `game/` per the backend data-sync test)
- Unit tests for `CaseTemplateLoader`, `ArtifactDocument`, and `wrong_delivery.json`
