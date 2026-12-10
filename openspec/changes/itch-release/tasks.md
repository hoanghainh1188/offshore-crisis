# Tasks

## 1. Release Script

- [ ] 1.1 Create executable `tools/itch_release.sh` supporting headless Web export, log error check, required file check (`index.html`, `index.js`, `index.wasm`, `index.pck`), `build/offshore-crisis-web.zip` packaging, `--skip-export`, `--push [target]` / `ITCH_TARGET`, and `--help`; verify `bash -n tools/itch_release.sh`, `--help`, missing-target error on `--push`, and full local export + zip creation.

## 2. Documentation

- [ ] 2.1 Create `docs/itch-release.md` covering itch.io page setup, HTML5 embed settings (`1280×720` / `640×360`, `SharedArrayBuffer` off), Vercel `ALLOWED_ORIGINS` (`https://html-classic.itch.zone`), `butler` and manual zip upload, and post-upload smoke check.
- [ ] 2.2 Update `README.md` to add the **Release (itch.io)** section referencing `tools/itch_release.sh` and `docs/itch-release.md`, and refresh stale pre-prototype lines.

## 3. Verification

- [ ] 3.1 Run `openspec validate --all --strict` and verify `tools/itch_release.sh` produces a valid `build/offshore-crisis-web.zip` with `index.html` at the root and no export errors.

## Workflow follow-up

- Open PR for review, archive `itch-release` on `change/itch-release` before merging into `main`, and close #14.
