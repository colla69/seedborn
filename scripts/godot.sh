#!/usr/bin/env bash
# Runs the pinned Godot version. Downloads it into a cache on first use.
# Works on Linux (x86_64 and arm64) and on macOS (one universal build for Intel and Apple Silicon).
set -euo pipefail

GODOT_VERSION="4.7.2-stable"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/seedborn/godot/$GODOT_VERSION"

case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) ZIP="Godot_v${GODOT_VERSION}_linux.x86_64"; INNER="$ZIP" ;;
  Linux-aarch64 | Linux-arm64) ZIP="Godot_v${GODOT_VERSION}_linux.arm64"; INNER="$ZIP" ;;
  Darwin-*) ZIP="Godot_v${GODOT_VERSION}_macos.universal"; INNER="Godot.app" ;;
  *) echo "godot.sh: no Godot build for $(uname -s) $(uname -m)." >&2; exit 1 ;;
esac
if [[ "$INNER" == *.app ]]; then
  BINARY="$CACHE_DIR/$INNER/Contents/MacOS/Godot"
else
  BINARY="$CACHE_DIR/$INNER"
fi

if [[ ! -x "$BINARY" ]]; then
  mkdir -p "$CACHE_DIR"
  tmp="$(mktemp -d "$CACHE_DIR/download.XXXXXX")"
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL -o "$tmp/godot.zip" \
    "https://github.com/godotengine/godot/releases/download/$GODOT_VERSION/$ZIP.zip"
  if [[ "$INNER" == *.app ]]; then
    # ditto keeps the symlinks and the signature of the app bundle, which a plain unzip can break.
    ditto -x -k "$tmp/godot.zip" "$tmp"
  else
    python3 -c "import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "$tmp/godot.zip" "$tmp"
  fi
  chmod +x "$tmp/${BINARY#"$CACHE_DIR/"}"
  # mv is atomic, so two worktrees downloading at once both end with a whole binary. An app is a
  # folder, and mv would put it inside a folder that is already there, so the first one stays.
  if [[ "$INNER" != *.app ]]; then
    mv -f "$tmp/$INNER" "$CACHE_DIR/$INNER"
  elif [[ ! -e "$CACHE_DIR/$INNER" ]]; then
    mv "$tmp/$INNER" "$CACHE_DIR/$INNER" || [[ -x "$BINARY" ]]
  fi
fi

exec "$BINARY" "$@"
