#!/usr/bin/env bash
# Runs every test in tests/ headless, or only the test files and folders given, such as
# ./scripts/test.sh tests/story tests/game/test_game_state.gd. Exits non-zero when a test fails.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/godot.sh --headless --path . --import >/dev/null 2>&1 || true

log="$(mktemp)"
trap 'rm -f "$log"' EXIT
status=0
./scripts/godot.sh --headless --path . --script res://tests/run_tests.gd -- "$@" 2>&1 | tee "$log" || status=$?

# Godot logs a script error and goes on, so a test that crashes would count as passed.
if grep -qE '^(SCRIPT )?ERROR:' "$log"; then
  echo "test.sh: Godot reported an error above, so the run fails." >&2
  exit 1
fi
exit "$status"
