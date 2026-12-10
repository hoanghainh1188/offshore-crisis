# Proposal

Owner: Antigravity (assigned by Harry)

## Why

The game now has its full investigation loop, endings, Vietnamese font support, and CC0 office pixel art, and CI already verifies the headless Web export on every PR. To ship the MVP web build to itch.io reliably (GDD §14, issue #14), the export, packaging, itch.io page/embed settings, backend CORS configuration, and post-upload smoke check need a repeatable script and clear documentation.

## What Changes

- Add a release script (`tools/itch_release.sh`) that exports the `"Web"` preset headless to `build/web/`, verifies all required web artifacts (`index.html`, `index.js`, `index.wasm`, `index.pck`) are present with no export errors, builds a zip (`build/offshore-crisis-web.zip`) for manual upload, and optionally pushes to itch.io via `butler` when `--push` and an itch target (`ITCH_TARGET` or `<user>/<slug>:html5`) are provided.
- Document the complete itch.io release checklist in `docs/itch-release.md` (page setup, HTML5 embed viewport `640×360` / `1280×720`, Vercel `ALLOWED_ORIGINS` including `https://html-classic.itch.zone`, `butler` vs manual zip upload, and post-upload smoke check).
- Link and summarize the itch.io release workflow in `README.md` (and clean up stale pre-prototype wording).

## Capabilities

### New Capabilities

- `itch-release`: Provides a repeatable Web export/packaging/upload script and documented itch.io page, embed, CORS, and smoke-check steps in `README.md` and `docs/itch-release.md`.

### Modified Capabilities

<!-- None -->

## Impact

- New script `tools/itch_release.sh`
- New guide `docs/itch-release.md`
- Updated `README.md`
- Unit/shell test or verification script check ensuring `tools/itch_release.sh` is executable, passes `bash -n`, and produces a valid zip without changing game behavior
