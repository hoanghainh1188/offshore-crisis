# Design

## Context

See `proposal.md` for motivation. `game/export_presets.cfg` already defines the `"Web"` preset (`exclude_filter="tests/*, addons/gut/*, .gutconfig.json"`, `variant/thread_support=false`, `export_path="../build/web/index.html"`). `backend/src/cors.ts` checks `Origin` against `ALLOWED_ORIGINS`.

## Goals / Non-Goals

**Goals:**
- Provide one zero-dependency POSIX/bash script `tools/itch_release.sh` that automates export, error/artifact checks, zip packaging, and optional `butler push`.
- Document the exact itch.io dashboard settings, Vercel CORS origin (`https://html-classic.itch.zone`), and smoke-check steps in `docs/itch-release.md` and `README.md`.

**Non-Goals:**
- Storing itch.io API keys or automating `butler` login in CI without an explicit user token.
- Changing `game/export_presets.cfg` or game code.

## Decisions

1. **Single release script (`tools/itch_release.sh`)**
   - Supports `--skip-export` (package/push an already-exported `build/web/`), `--push [target]` (or `ITCH_TARGET` env var, e.g. `hoanghainh/offshore-crisis:html5`), and `--help`.
   - Checks `godot` is on `PATH` (unless `--skip-export`), runs `godot --headless --path game --import` and `--export-release "Web" ../build/web/index.html`, greps the export log for `ERROR:|SCRIPT ERROR|Parse Error`, verifies `index.html`, `index.js`, `index.wasm`, `index.pck` exist, and creates `build/offshore-crisis-web.zip` with `index.html` at the archive root (required by itch.io HTML5 uploads).

2. **Documentation split (`README.md` + `docs/itch-release.md`)**
   - Keep `README.md` concise with a **Release (itch.io)** section linking to `docs/itch-release.md` and showing the `tools/itch_release.sh` commands.
   - Put the full step-by-step checklist (page setup, embed settings, Vercel `ALLOWED_ORIGINS`, smoke check) in `docs/itch-release.md`.

## Risks / Trade-offs

- [CORS mismatch on itch.io] → Explicitly document `https://html-classic.itch.zone` in `docs/itch-release.md` and include an AI-reply check in the post-upload smoke check.
