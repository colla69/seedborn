#!/usr/bin/env bash
# Issue #115: plays a speech clip at 1×, 1.25× and 1.5× with the pitch corrected, and
# prints each recording's speech length and pitch against 1×. Desktop records Godot's
# master bus; the web build runs in Chromium and WebKit, in sample and stream playback.
# Recordings go to build/voice_speed/.
#   ./tools/voice_speed/check.sh            desktop and web
#   ./tools/voice_speed/check.sh --desktop  desktop only
set -euo pipefail
cd "$(dirname "$0")/../.."

out=build/voice_speed
rm -rf "$out/desktop" "$out"/web-*
mkdir -p "$out"
# Without it, Godot imports the recordings, and the next web export ships them.
touch "$out/.gdignore"
./scripts/godot.sh --headless --path . --import >/dev/null 2>&1 || true
./scripts/godot.sh --headless --path . res://tools/voice_speed/voice_speed_test.tscn -- --out="$out/desktop"

status=0
if [[ "${1:-}" != "--desktop" ]]; then
  # The game's export installs the export templates.
  ./scripts/export.sh web >/dev/null
  mkdir -p "$out/web"
  ./scripts/godot.sh --headless --path . --export-release "Voice speed test (web)" "$out/web/index.html"
  [[ -d node_modules/@playwright/test ]] || npm ci
  npx playwright install chromium webkit >/dev/null
  npx playwright test -c tools/voice_speed/playwright.config.mjs || status=$?
fi

takes=(speed_1.00 speed_1.25 speed_1.50 speed_1.50_uncorrected)
for dir in "$out/desktop" "$out"/web-*; do
  [[ -f "$dir/speed_1.00.wav" ]] || continue
  files=()
  for take in "${takes[@]}"; do files+=("$dir/$take.wav"); done
  echo "== $dir"
  ./scripts/godot.sh --headless --path . --script res://tools/voice_speed/analyze.gd -- "${files[@]}" \
    | grep -v '^Godot Engine' || status=$?
done
exit "$status"
