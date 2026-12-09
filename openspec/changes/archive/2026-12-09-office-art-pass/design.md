# Design

## Context

See `proposal.md` for motivation. The game runs at `640×360` (`project.godot`, `canvas_items` stretch). `OfficeRoom` uses `ColorRect` for `Floor` and `EntranceDoor`, `Polygon2D` under `Solids/*` for walls and desks, `Player` uses a `Polygon2D` (`Body`), and `Interactable` builds a `Polygon2D` (`$Visual`) in `_ready()` from `body_size` and `color`.

## Goals / Non-Goals

**Goals:**
- Replace all visible placeholder shapes in `OfficeRoom`, `Player`, and `Interactable` with cohesive top-down 2D pixel-art PNGs under `game/assets/art/`, generated deterministically via `tools/generate_office_art.py` (CC0).
- Preserve `Interactable`'s fallback `Polygon2D` when `sprite_texture` is null so any standalone test instantiating `Interactable` without a texture still works.
- Keep all `CollisionShape2D` shapes, `InteractionArea` shapes, `EntranceSpawn`, and `NameLabel` offsets intact.

**Non-Goals:**
- Animated walk cycles or multi-frame NPC idle animations (static crisp sprites are sufficient for the MVP art pass).
- Reworking UI panels (`ArtifactViewer`, `DialoguePanel`, `ClueBoard`, `ReportForm`, `EndingScreen`).

## Decisions

1. **Sprite-based `OfficeRoom`, `Player`, and `Interactable`**
   - `OfficeRoom`: replace `Floor` (`ColorRect`) with `TextureRect` (`640×360` tiled/patterned floor texture), `EntranceDoor` (`ColorRect`) with `Sprite2D`, and each `Solids/*/Visual` (`Polygon2D`) with `Sprite2D` (`texture_filter = 1` / Nearest).
   - `Player`: replace `Body` (`Polygon2D`) with `Sprite2D` (`texture_filter = 1`), keeping `CollisionShape2D` (`12×15`) and `InteractionSensor` untouched.
   - `Interactable`: add `@export var sprite_texture: Texture2D = null` and a `$Sprite` (`Sprite2D`, `texture_filter = 1`) node in `interactable.tscn`. In `_ready()`, if `sprite_texture != null`, assign `$Sprite.texture = sprite_texture` and hide `$Visual`; otherwise keep `$Visual` visible.

2. **Deterministic CC0 pixel-art generator (`tools/generate_office_art.py`)**
   - Generates crisp, palette-coherent top-down pixel-art PNGs directly into `game/assets/art/` using Python (no external binary/license ambiguity; 100% CC0 authored for this repo).

## Risks / Trade-offs

- [NameLabel contrast against new floor/sprites] → Keep a warm, light-toned office floor palette so dark `#262633` `NameLabel` and `ZoneLabels` remain clearly legible at `640×360`, and verify visually in the Web build.
