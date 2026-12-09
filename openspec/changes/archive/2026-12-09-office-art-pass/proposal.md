# Proposal

Owner: Antigravity (assigned by Harry)

## Why

The office room, furniture, interactive objects, NPCs, and player character currently render as flat placeholder `ColorRect` and `Polygon2D` shapes (`docs/gdd.md` §16, issue #13). Replacing them with cohesive top-down pixel-art sprites before the itch.io release (#14) gives the game a readable, finished visual identity at its `640×360` viewport without altering gameplay or collision bounds.

## What Changes

- Create original CC0 top-down pixel-art sprites under `game/assets/art/` for the office floor, walls, entrance door, furniture (`DevDesks`, `QaDesk`, `CenterTable`, `CoffeeCounter`, `ComtorDesk`), interactive objects (`DocumentShelf`, `PcTerminal`, `MeetingScreen`), the 4 office NPCs (`Linh`, `Trang`, `Minh`, `Hana`), and the `Player`.
- Update `OfficeRoom`, `Player`, and `Interactable` to render the pixel-art sprites with crisp nearest-neighbor filtering while keeping every collision shape, spawn position, interaction area, and gameplay behavior unchanged.
- Credit all new art assets as CC0 in `assets/CREDITS.md` and resolve the art style open question in `docs/gdd.md` §16.

## Capabilities

### New Capabilities

- `office-art`: Replaces placeholder shapes in the office room, NPCs, objects, and player with CC0 top-down pixel-art sprites credited in `assets/CREDITS.md`, preserving all collision and interaction behavior.

### Modified Capabilities

<!-- None -->

## Impact

- New CC0 PNG assets in `game/assets/art/` and asset generator script in `tools/generate_office_art.py`
- `game/office/office_room.tscn`, `game/player/player.tscn`, `game/interaction/interactable.gd` and `.tscn`
- `assets/CREDITS.md` and `docs/gdd.md` (§16)
- Unit/integration tests verifying sprites load, placeholder visuals are replaced, and existing movement/interaction tests remain green
