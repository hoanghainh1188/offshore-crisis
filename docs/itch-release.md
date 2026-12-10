# Publishing Offshore Crisis on itch.io

This guide covers exporting the Godot 4.7.2 Web build, configuring the itch.io project
and backend CORS, uploading the build, and running a post-upload smoke check.

## 1. Prerequisites

- **Godot 4.7.2-stable** (standard build) on `PATH` as `godot`, with **4.7.2.stable** export templates installed.
- `zip` installed on `PATH`.
- Optional for CLI upload: itch.io [`butler`](https://itch.io/docs/butler/) installed and logged in (`butler login`).

## 2. Backend CORS Setup (Vercel)

Because itch.io serves HTML5 games inside an iframe on `https://html-classic.itch.zone`,
the backend's `ALLOWED_ORIGINS` environment variable on Vercel must include that origin
for live AI NPC replies and report grading to work:

```text
https://html-classic.itch.zone
```

If `ALLOWED_ORIGINS` omits it, browser requests to `https://offshore-crisis-backend.vercel.app`
are blocked by CORS and the game automatically falls back to offline dialogue and keyword grading.

## 3. itch.io Page & Embed Settings

In your itch.io project dashboard (**Edit game**):

- **Kind of project**: `HTML`
- **Embed options**:
  - **Viewport dimensions**: `1280` × `720` (clean 2× scale of the `640×360` game canvas) or `640` × `360`
  - **Fullscreen button**: Enabled
  - **SharedArrayBuffer support**: Not required (`variant/thread_support=false` in `game/export_presets.cfg`)
- **Upload**:
  - If uploading manually, upload `build/offshore-crisis-web.zip` and check **"This file will be played in the browser"**.

## 4. Export, Package, and Upload

Run from the repository root:

```bash
# Export "Web" preset headless, verify core files, and create build/offshore-crisis-web.zip
./tools/itch_release.sh
```

To push directly with `butler`:

```bash
./tools/itch_release.sh --push <user>/offshore-crisis:html5
# or: ITCH_TARGET=<user>/offshore-crisis:html5 ./tools/itch_release.sh --push
```

Use `--skip-export` to re-package or push an already-exported `build/web/` directory.

## 5. Post-Upload Smoke Check

After publishing (or saving as Draft/Restricted for testing):

1. Open the itch.io page and click **Run Game**.
2. Open browser DevTools Console and confirm there are **0** JavaScript or WebAssembly errors.
3. On the **09:00 Briefing** screen, click **Start** to enter the office.
4. Walk with **WASD** / arrow keys and press **E** on **Document Shelf** and an NPC:
   - Confirm the pixel-art office renders crisply and Japanese/Vietnamese text shows no empty boxes.
   - Confirm asking an NPC works with no CORS errors in DevTools Network/Console.
5. Verify the **Report Form**, **17:00 Meeting**, **Ending & Reveal** screen, and **New case** button complete a full run cleanly.
