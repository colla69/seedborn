#!/usr/bin/env bash
# Runs every test in tests/ headless. Exits non-zero when a test fails.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/godot.sh --headless --path . --import >/dev/null 2>&1 || true
./scripts/godot.sh --headless --path . --script res://tests/run_tests.gd
