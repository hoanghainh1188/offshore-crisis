# Notes — itch-release

## 2026-12-10 — Proposal

- Created OpenSpec change `itch-release` (#14) to script and document the MVP Web release to itch.io.
- Includes `https://html-classic.itch.zone` in the Vercel `ALLOWED_ORIGINS` checklist so the live AI backend works inside itch.io's HTML5 iframe.

## 2026-12-10 — Implementation

- Added executable `tools/itch_release.sh`, `docs/itch-release.md`, and updated `README.md`.
- Verified `bash -n`, `--help`, `--push` missing-target error, and full export producing `build/offshore-crisis-web.zip` (9 files with `index.html` at root).
