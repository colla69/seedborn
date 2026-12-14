#!/usr/bin/env bash
# Checks style and the determinism rule. Exits non-zero on any problem.
# With --fix, formats the files first.
set -euo pipefail
cd "$(dirname "$0")/.."

GDTOOLKIT_VERSION="4.5.0"
VENV="${XDG_CACHE_HOME:-$HOME/.cache}/seedborn/gdtoolkit/$GDTOOLKIT_VERSION"
if [[ ! -x "$VENV/bin/gdlint" ]]; then
  mkdir -p "${VENV%/*}"
  # A venv cannot move after it is built, so two runs at once take turns with a lock.
  (
    flock 9
    if [[ ! -x "$VENV/bin/gdlint" ]]; then
      rm -rf "$VENV"
      python3 -m venv "$VENV"
      "$VENV/bin/pip" install -q --disable-pip-version-check "gdtoolkit==$GDTOOLKIT_VERSION"
    fi
  ) 9>"$VENV.lock"
fi

files=()
while IFS= read -r file; do files+=("$file"); done < <(git ls-files '*.gd')
if [[ "${1:-}" == "--fix" ]]; then
  "$VENV/bin/gdformat" "${files[@]}"
fi
"$VENV/bin/gdformat" --check "${files[@]}"
"$VENV/bin/gdlint" "${files[@]}"

# Determinism: every random draw in generation code goes through seed_rng.gd.
# UI code, such as a "New seed" button, may pick a fresh seed with randi().
if grep -rnE '\b(randi|randf|randi_range|randf_range|randfn|randomize)\(|RandomNumberGenerator' src/core/ src/world/ src/evolution/ \
    | grep -v '^src/core/seed_rng.gd:'; then
  echo "Determinism rule: use src/core/seed_rng.gd for randomness (see CLAUDE.md)." >&2
  exit 1
fi
echo "lint ok"
