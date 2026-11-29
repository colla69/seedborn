#!/usr/bin/env bash
# Exports the web build and runs the browser tests in web-tests/ against it, on an
# emulated iPhone and a small Android phone. Screenshots and a report go to build/.
#   ./scripts/web_test.sh            export, then test
#   ./scripts/web_test.sh --no-export  test the build already in build/web/
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "${1:-}" != "--no-export" ]]; then
  ./scripts/export.sh web
fi
if [[ ! -d node_modules/@playwright/test ]]; then
  npm ci
fi
npx playwright install chromium webkit >/dev/null
npx playwright test
