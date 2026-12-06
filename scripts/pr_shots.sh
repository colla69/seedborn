#!/usr/bin/env bash
# Puts PNGs on the branch shots/pr-<N> and prints Markdown that shows them, for the body
# or a comment of pull request N. The images never reach dev. GitHub shows them to anyone
# who can read the repository.
#   ./scripts/pr_shots.sh 194 build/shots/before.png build/shots/after.png
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# -lt 2 || ! "$1" =~ ^[0-9]+$ ]]; then
  echo "usage: scripts/pr_shots.sh <pr number> <file.png>..." >&2
  exit 1
fi
branch="shots/pr-$1"
shift
repo="$(git remote get-url origin | sed -E 's#(git@github.com:|https://github.com/)##; s#\.git$##')"

# A later run for the same pull request adds to the branch. ls-remote exits with 2 when
# the branch does not exist yet; any other failure stops the script.
parent=()
found=0
git ls-remote --exit-code origin "refs/heads/$branch" >/dev/null || found=$?
if [[ $found -eq 0 ]]; then
  git fetch -q origin "refs/heads/$branch"
  parent=(-p "$(git rev-parse FETCH_HEAD)")
elif [[ $found -ne 2 ]]; then
  exit "$found"
fi

# Builds the commit in a private index, so the checkout and its index stay as they are.
# git reads an existing empty file as a broken index, so the file is removed and only its
# name is kept.
index="$(mktemp)"
rm -f "$index"
trap 'rm -f "$index"' EXIT
export GIT_INDEX_FILE="$index"
if [[ ${#parent[@]} -gt 0 ]]; then
  git read-tree "${parent[1]}"
else
  git read-tree --empty
fi
for file in "$@"; do
  blob="$(git hash-object -w -- "$file")"
  git update-index --add --cacheinfo "100644,$blob,$(basename -- "$file")"
done
commit="$(git commit-tree "$(git write-tree)" "${parent[@]}" -m "Screenshots for pull request ${branch#shots/pr-}")"
git push -q origin "$commit:refs/heads/$branch"
for file in "$@"; do
  name="$(basename -- "$file")"
  echo "![${name%.*}](https://github.com/$repo/blob/$commit/$name?raw=true)"
done
