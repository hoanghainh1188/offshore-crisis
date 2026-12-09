# office-art Specification

## Purpose
Replaces placeholder shapes in the office room, NPCs, interactive objects, and player
with CC0 top-down pixel-art sprites credited in `assets/CREDITS.md`, without changing
collision bounds or gameplay behavior.

## Requirements

### Requirement: Office room and characters use pixel-art sprites
The shipped `OfficeRoom`, `Player`, and every `Interactable` (the 4 office NPCs and 3
interactive objects) SHALL render non-empty pixel-art textures instead of flat
placeholder `ColorRect` or `Polygon2D` shapes, with nearest-neighbor texture filtering.

#### Scenario: Office room furniture and floor use sprites
- **WHEN** `OfficeRoom` is loaded
- **THEN** the floor, walls, entrance door, and all five furniture pieces render
  pixel-art textures with no placeholder `Polygon2D` or `ColorRect` visuals visible

#### Scenario: Player and interactables use distinct sprites
- **WHEN** `OfficeRoom` is loaded
- **THEN** `Player` and every `Interactable` (`Linh`, `Trang`, `Minh`, `Hana`,
  `DocumentShelf`, `PcTerminal`, `MeetingScreen`) display a loaded `Texture2D` sprite

### Requirement: Gameplay, collisions, and credits remain intact
Replacing placeholder visuals SHALL NOT change any collision shape size, spawn position,
interaction area, or gameplay behavior. Every art asset added SHALL be CC0 or properly
licensed and credited in `assets/CREDITS.md`.

#### Scenario: Movement and interaction behavior are unchanged
- **WHEN** the full movement and interaction test suites run against the updated scenes
- **THEN** all player movement, wall/desk collision, and interaction tests pass unchanged

#### Scenario: Assets are credited
- **WHEN** `assets/CREDITS.md` is inspected
- **THEN** it credits the `game/assets/art/` office sprites with their CC0 license
