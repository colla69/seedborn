#!/usr/bin/env bash
# Runs the pinned Godot version. Downloads it into a cache on first use.
set -euo pipefail

GODOT_VERSION="4.7.2-stable"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/seedborn/godot/$GODOT_VERSION"
BINARY="$CACHE_DIR/Godot_v${GODOT_VERSION}_linux.x86_64"

if [[ ! -x "$BINARY" ]]; then
  mkdir -p "$CACHE_DIR"
  tmp="$(mktemp -d "$CACHE_DIR/download.XXXXXX")"
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL -o "$tmp/godot.zip" \
    "https://github.com/godotengine/godot/releases/download/$GODOT_VERSION/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
  python3 -c "import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "$tmp/godot.zip" "$tmp"
  chmod +x "$tmp/Godot_v${GODOT_VERSION}_linux.x86_64"
  # mv is atomic, so two worktrees downloading at once both end with a whole binary.
  mv -f "$tmp/Godot_v${GODOT_VERSION}_linux.x86_64" "$BINARY"
fi

exec "$BINARY" "$@"
