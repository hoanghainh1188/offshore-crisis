# Notes — office-art-pass

## 2026-12-09 — Proposal

- Harry selected Option 2 for #13: generate original CC0 top-down pixel-art sprites in-repo matching each desk, interactive object, NPC, and player at `640×360`, credited in `assets/CREDITS.md`.
- All collision shapes (`Solids/*`, `Player/CollisionShape2D`, `Interactable/BodyShape`, `Interactable/InteractionArea`) and gameplay logic remain unchanged.

## 2026-12-09 — Implementation

- Added `tools/generate_office_art.py` generating 17 CC0 top-down pixel-art PNGs in `game/assets/art/`.
- Updated `Interactable` (optional `sprite_texture` + `$Sprite`), `Player` (`12×15` `Sprite2D` matching collider), and `OfficeRoom` (floor, walls, door, 5 desks/counters, 4 NPCs, 3 objects) with Nearest filtering.
- Updated `test_player_visual_bounds.gd` to check `Sprite2D.get_rect()`, added `test_office_art.gd`, credited assets in `assets/CREDITS.md`, and resolved §16 in `docs/gdd.md`.
