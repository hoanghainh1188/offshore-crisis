# Tasks

## 1. Art Verification Tests (Test-First)

- [ ] 1.1 Write failing unit/integration tests in `game/tests/integration/test_office_art.gd` asserting that `OfficeRoom` has no `ColorRect` or `Polygon2D` placeholders visible on `Floor`, `EntranceDoor`, or `Solids/*`, that `Player` uses a `Sprite2D` with a non-null `Texture2D`, that every `Interactable` in `OfficeRoom` has a non-null `sprite_texture` and hidden `Visual` polygon, and that `assets/CREDITS.md` mentions `game/assets/art/`.

## 2. CC0 Pixel-Art Assets & Scene Integration

- [ ] 2.1 Create `tools/generate_office_art.py` to generate CC0 top-down pixel-art PNGs in `game/assets/art/` (`floor.png`, `wall_h.png`, `wall_v.png`, `entrance_door.png`, `dev_desks.png`, `qa_desk.png`, `center_table.png`, `coffee_counter.png`, `comtor_desk.png`, `player.png`, `npc_linh.png`, `npc_trang.png`, `npc_minh.png`, `npc_hana.png`, `document_shelf.png`, `pc_terminal.png`, `meeting_screen.png`) and run it.
- [ ] 2.2 Update `game/interaction/interactable.gd` and `.tscn` (optional `sprite_texture` + `$Sprite` with Nearest filter), `game/player/player.tscn` (`Sprite2D` replacing `Polygon2D`), and `game/office/office_room.tscn` (wire all floor, wall, door, furniture, NPC, and object sprites without changing collision shapes or positions), so `test_office_art.gd` passes.
- [ ] 2.3 Credit the new CC0 sprites in `assets/CREDITS.md` and mark the art style item resolved in `docs/gdd.md` §16.

## 3. Full Verification

- [ ] 3.1 Run full GUT suite (`godot --headless --path game -s addons/gut/gut_cmdln.gd`) and headless Web export (`godot --headless --path game --export-release "Web" ../build/web/index.html`) and verify all tests pass with no export errors.

## Workflow follow-up

- Open PR for QA (tests, Web build preview at `640×360`, acceptance criteria), then archive `office-art-pass` on `change/office-art-pass` before merging into `main`.
