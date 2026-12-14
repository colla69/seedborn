#!/usr/bin/env bash
# Renders a screen at 720x1280 into a PNG. Usage and steps: tools/screenshot.gd.
#   ./scripts/screenshot.sh build/shots/map.png map 42 press=LegendButton
# Needs a display (X11 or Wayland on Linux; macOS always has one), since a headless Godot draws nothing.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" != Darwin && -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
  echo "screenshot.sh: no display; Godot needs one to render." >&2
  exit 1
fi
./scripts/godot.sh --headless --path . --import >/dev/null 2>&1 || true
out="$1"
[[ "$out" == /* ]] || out="$PWD/$out"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT
rm -f "$out"
status=0
./scripts/godot.sh --path . --script res://tools/screenshot.gd -- "$out" "${@:2}" >"$log" 2>&1 || status=$?
# Engine errors that do not stop the render, such as a missing speech service, are fine.
if [[ $status -ne 0 || ! -f "$out" ]]; then
  cat "$log" >&2
  exit 1
fi
echo "saved $out"
