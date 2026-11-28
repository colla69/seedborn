#!/usr/bin/env bash
# Creates the Android signing key once and stores it as GitHub secrets for CI.
# The key stays in secrets/ in the repo, which git ignores, so the owner's backups
# of the project folder include it. Without the same key, a new APK cannot update
# an installed one.
# Usage: ./scripts/make_signing_key.sh owner/repo
set -euo pipefail
repo="${1:?Usage: ./scripts/make_signing_key.sh owner/repo}"
dir="$(cd "$(dirname "$0")/.." && pwd)/secrets"
git -C "$dir/.." check-ignore -q "$dir/" || { echo "secrets/ is not ignored by git. Stopping." >&2; exit 1; }
keystore="$dir/android-signing.keystore"

mkdir -p "$dir" && chmod 700 "$dir"
if [[ -e "$keystore" ]]; then
  echo "A key already exists at $keystore. Delete it first to make a new one." >&2
  exit 1
fi
password="$(python3 -c 'import secrets; print(secrets.token_urlsafe(18))')"
keytool -genkeypair -keystore "$keystore" -storetype PKCS12 -alias seedborn \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass "$password" -keypass "$password" -dname "CN=Seedborn Prototype"
chmod 600 "$keystore"
printf 'alias=seedborn\npassword=%s\n' "$password" > "$dir/android-signing.txt"
chmod 600 "$dir/android-signing.txt"

base64 -w0 "$keystore" | gh secret set SEEDBORN_KEYSTORE_BASE64 -R "$repo"
printf '%s' "$password" | gh secret set SEEDBORN_KEYSTORE_PASSWORD -R "$repo"
echo "Key saved in $dir and stored as secrets in $repo."
