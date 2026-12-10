#!/usr/bin/env bash
# Export the Godot "Web" preset, verify core output files, package a zip for itch.io,
# and optionally push to itch.io via butler.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WEB_DIR="$ROOT/build/web"
ZIP_PATH="$ROOT/build/offshore-crisis-web.zip"
LOG_PATH="$ROOT/build/web-export.log"
REQUIRED_FILES=(index.html index.js index.wasm index.pck)

SKIP_EXPORT=0
PUSH=0
TARGET="${ITCH_TARGET:-}"

usage() {
  cat <<'EOF'
Usage: tools/itch_release.sh [options]

Options:
  --skip-export       Package/push existing build/web/ without re-exporting
  --push [target]     Push build/web/ to itch.io via butler (or set ITCH_TARGET,
                      e.g. <user>/offshore-crisis:html5)
  -h, --help          Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-export)
      SKIP_EXPORT=1
      shift
      ;;
    --push)
      PUSH=1
      if [[ $# -gt 1 && "${2:0:1}" != "-" ]]; then
        TARGET="$2"
        shift 2
      else
        shift
      fi
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ $PUSH -eq 1 && -z "$TARGET" ]]; then
  echo "Error: --push requires a target argument or ITCH_TARGET (e.g. <user>/offshore-crisis:html5)." >&2
  exit 2
fi

if [[ $SKIP_EXPORT -eq 0 ]]; then
  if ! command -v godot >/dev/null 2>&1; then
    echo "Error: 'godot' (4.7.2-stable) is not on PATH." >&2
    exit 1
  fi
  rm -rf "$WEB_DIR"
  mkdir -p "$WEB_DIR"
  godot --headless --path "$ROOT/game" --import
  godot --headless --path "$ROOT/game" --export-release "Web" "$WEB_DIR/index.html" 2>&1 | tee "$LOG_PATH"
  if grep -E "ERROR:|SCRIPT ERROR|Parse Error" "$LOG_PATH" >/dev/null 2>&1; then
    echo "Error: Godot reported errors during Web export. See $LOG_PATH." >&2
    exit 1
  fi
fi

for f in "${REQUIRED_FILES[@]}"; do
  if [[ ! -f "$WEB_DIR/$f" ]]; then
    echo "Error: missing required export file $WEB_DIR/$f" >&2
    exit 1
  fi
done

rm -f "$ZIP_PATH"
(cd "$WEB_DIR" && zip -q -r "$ZIP_PATH" .)
echo "Packaged: $ZIP_PATH"

if [[ $PUSH -eq 1 ]]; then
  if ! command -v butler >/dev/null 2>&1; then
    echo "Error: 'butler' is not on PATH. Install itch.io butler or upload $ZIP_PATH manually." >&2
    exit 1
  fi
  butler push "$WEB_DIR" "$TARGET"
fi
