#!/usr/bin/env bash
# Prints the seed stories from tools/print_stories.gd.
#   ./scripts/stories.sh           stories of the working tree
#   ./scripts/stories.sh <commit>  stories of that commit, from a temporary worktree
# Exits non-zero when Godot logs an error.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
godot="$root/scripts/godot.sh"
tmp="$(mktemp -d)"
tree="$root"

cleanup() {
  if [[ "$tree" != "$root" ]]; then
    git -C "$root" worktree remove --force "$tree" >/dev/null 2>&1 || true
  fi
  rm -rf "$tmp"
  git -C "$root" worktree prune >/dev/null 2>&1 || true
}
trap cleanup EXIT

if [[ $# -gt 0 ]]; then
  tree="$tmp/tree"
  git -C "$root" worktree add --quiet --detach "$tree" "$1"
fi

if [[ ! -f "$tree/tools/print_stories.gd" ]]; then
  echo "stories.sh: ${1:-the working tree} has no tools/print_stories.gd" >&2
  exit 1
fi

# A fresh worktree has no import cache yet; its output is noise, as in test.sh.
"$godot" --headless --path "$tree" --import >/dev/null 2>&1 || true
status=0
# A script error stops _initialize before quit(), and Godot would then run forever.
timeout 120 "$godot" --headless --path "$tree" --script res://tools/print_stories.gd >"$tmp/log" 2>&1 || status=$?
grep -v '^Godot Engine v' "$tmp/log" || true

if [[ $status -ne 0 ]] || grep -qE '^(SCRIPT )?ERROR' "$tmp/log"; then
  echo "stories.sh: Godot failed or logged an error" >&2
  exit 1
fi
