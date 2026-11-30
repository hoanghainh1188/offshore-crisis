# Proposal

## Why

The grader (`backend-grade-report`, PR #37) sets `blamed_wrong_person`, which triggers the
**Wrong Culprit** ending. Today the only rule is "naming a person who is in the chain is not
the wrong person", left to the model's judgement. That is too loose: in `chat_only_change`
Minh is in the chain but only followed the spec, and in `lost_in_translation` Hana is in the
chain but putting all the blame on her is scapegoating. Who may and may not be blamed is part
of the case truth, so (pillar 2: the game owns the truth) it belongs in the case data, not in
the model's guess. PR #37 waits for this change.

## What Changes

- Each variant in `game/case/templates/wrong_delivery.json` gets a `blame` object:
  - `not_to_blame` (required, non-empty): NPC ids that it is wrong to blame for this root
    cause at all;
  - `not_sole_blame`: NPC ids that share part of the cause but must not carry it alone
    (blaming only them, without the process gap, is scapegoating);
  - `may_blame`: NPC ids a report may fairly name as owning part of the cause;
  - `responsible` (required, non-empty): one-line texts naming the process gap that really
    owns the cause.
  - Every template NPC is in exactly one of the three id lists per variant, so the grader
    never has to guess about an unlisted person.
- Each red herring may list `implicates`: NPC ids that a report would wrongly blame if it
  took that red herring as the cause.
- `CaseTemplateLoader` validates the new fields (unknown NPC ids, empty required lists, an
  NPC missing from or repeated across the three lists, `implicates` on a chain fact) and
  `CaseTemplate` exposes them as typed fields.
- GUT tests and broken-template fixtures for the new rules; the minimal valid fixture gains
  a `blame` object.
- `backend/data/` copy of the template is re-synced (`npm run sync-data`); the backend does
  not use the fields yet (PR #37 will).
- GDD §5, §10 (rubric note) and §11 (Wrong Culprit condition) describe the data-driven rule.
- **BREAKING** (template format): a variant without `blame` is refused. Only one template
  exists and it is updated in the same change.

Out of scope: grader prompt and rubric changes (PR #37), game-side keyword fallback
(PR #38), showing blame data on the ending screen, adding the fields to the Truth Sheet.

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `case-generation`: the Wrong Delivery template content requirement gains per-variant blame
  data and red herring `implicates`; new requirements say every NPC is classified in every
  variant; the invalid-template requirement gains blame validation rules.

## Impact

- Data: `game/case/templates/wrong_delivery.json`, `backend/data/game/case/templates/wrong_delivery.json` (synced copy).
- Code: `game/case/case_template_loader.gd`, `game/case/case_template.gd`.
- Tests: `game/tests/unit/test_case_template_loader.gd`,
  `game/tests/unit/test_wrong_delivery_template.gd`, `game/tests/fixtures/case/*.json`.
- Docs: `docs/gdd.md` §5, §10, §11.
- No runtime behavior change in the game (nothing reads the fields yet); unblocks PR #37.
