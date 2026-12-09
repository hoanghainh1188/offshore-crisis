# Design

## Context

See `proposal.md` for motivation. Currently `CaseTemplate.Fact` stores a single `text: String`, which `ArtifactDocument.build()` inserts verbatim into the artifact document, while `TruthSheet`, `ClueBoardState`, `NpcDialogue`, and `backend/` prompts/grader all reference facts by `fact.id` (and shared `fact.text` for NPC/grader context).

## Goals / Non-Goals

**Goals:**
- Support optional per-artifact phrasing on `CaseTemplate.Fact` with zero impact on `fact.id` tracking, clue board deduplication, NPC dialogue, or report grading.
- Validate per-artifact phrasing in `CaseTemplateLoader` so typos or invalid artifact types fail fast on load.
- Keep `backend/data/game/case/templates/wrong_delivery.json` in sync with `game/case/templates/wrong_delivery.json` so the backend data-sync test stays green.

**Non-Goals:**
- Per-NPC phrasing (NPCs already rephrase `fact.text` through dialogue lines and the AI backend).
- Changing clue card display text or `fact_ids` structure.

## Decisions

1. **Field name `artifact_text` on template JSON and `CaseTemplate.Fact`**
   - In JSON: optional `"artifact_text": { "<artifact_type>": "<one-line text>" }` on any fact object (chain fact or red herring).
   - In GDScript: `var artifact_text: Dictionary[StringName, String] = {}` on `CaseTemplate.Fact`, plus a helper `func text_for_artifact(type: StringName) -> String` that returns `artifact_text.get(type, text)`.
   - *Alternative considered*: Putting phrasing inside `holders` (e.g. `{ "holder": "artifact:git_log", "text": "..." }`). Rejected because `holders` is already a flat `Array[String]` used across Godot and `backend/src/` Zod schemas; keeping `holders` unchanged avoids breaking `backend/src/game-data.ts` and `backend/src/grade/case-truth.ts`.
   - *Backend compatibility*: `backend/src/game-data.ts` and `backend/src/grade/case-truth.ts` parse `Fact` with `z.object({ id: z.string(), text: z.string() })`, which by default strips unknown keys like `artifact_text` without failing. We will verify with `npm test` in `backend/`.

2. **Validation rules in `CaseTemplateLoader`**
   - If `artifact_text` is present on a fact:
     - Must be a JSON object (`TYPE_DICTIONARY`).
     - Each key must be a valid `CaseTemplate.ARTIFACT_TYPES` value (`ticket`, `git_log`, `chat_log`, `spec_doc`, `meeting_notes`), AND `"artifact:%s" % key` must be present in that fact's `holders` list (prevents dead phrasing for an artifact that can never hold the fact).
     - Each value must be a non-empty string (`_is_text`).

3. **Artifact rendering in `ArtifactDocument.build()`**
   - Replace `fact.text` with `fact.text_for_artifact(type)` when inserting into `body`.
   - `doc.fact_ids.append(fact.id)` and RNG draw order remain untouched, preserving determinism for existing seeds.

4. **Shipped `wrong_delivery.json` phrasing**
   - For `fact_coc_no_ticket` (`holders`: `["npc:minh", "artifact:ticket", "artifact:git_log"]`):
     - Shared `text`: `"No ticket was created for the change, so Minh built the export from the original spec."`
     - `artifact_text.git_log`: `"c9a4e12 2026-11-24 minh  feat(export): group rows by calendar month"` (matches `artifact_filler.json` git commit style, with no ticket ID, contrasting with filler commits that reference `OC-142` or showing an un-ticketed commit).

## Risks / Trade-offs

- [Clue card text vs. artifact line wording] → Clue cards and `fact.text` keep the shared summary text, while the artifact shows the in-universe line; both share the same `fact.id` so discovery and grading behave identically.
- [Backend data sync] → Any edit to `game/case/templates/wrong_delivery.json` must be mirrored to `backend/data/game/case/templates/wrong_delivery.json`; we will run `backend` `npm test` to verify.
