# itch-release Specification

## Purpose
Defines the repeatable Web export, packaging, itch.io page/embed setup, and post-upload
smoke-check workflow for publishing Offshore Crisis on itch.io.

## Requirements

### Requirement: Web release script exports and packages the build
The repository SHALL provide a shell script (`tools/itch_release.sh`) that exports the
Godot `"Web"` preset headless to `build/web/index.html`, fails if export errors occur or
required files (`index.html`, `index.js`, `index.wasm`, `index.pck`) are missing, and
packages `build/offshore-crisis-web.zip`. When `--push` is passed with an itch target, it
SHALL push `build/web` via `butler`.

#### Scenario: Local export and zip packaging
- **WHEN** `tools/itch_release.sh` runs without `--push`
- **THEN** it exports `"Web"` headless to `build/web/index.html`, verifies all four core
  web files exist, and writes `build/offshore-crisis-web.zip` containing `index.html` at
  its root

#### Scenario: Push requires butler and target
- **WHEN** `tools/itch_release.sh --push` runs without `ITCH_TARGET` or a target argument
- **THEN** it exits non-zero with a clear usage error before invoking `butler`

### Requirement: README and release guide document itch.io setup and smoke check
`README.md` and `docs/itch-release.md` SHALL document the itch.io page settings (HTML5
kind, `1280×720` or `640×360` viewport, `SharedArrayBuffer` not required), Vercel
`ALLOWED_ORIGINS` (`https://html-classic.itch.zone`), upload steps (`butler` or zip), and
a post-upload smoke check.

#### Scenario: Release documentation covers setup, CORS, and smoke check
- **WHEN** `README.md` and `docs/itch-release.md` are inspected
- **THEN** both reference `tools/itch_release.sh` and cover page setup, embed dimensions,
  `https://html-classic.itch.zone` CORS, and the post-upload smoke check
