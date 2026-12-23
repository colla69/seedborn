#!/usr/bin/env bash
# Builds the game for one platform into build/.
# Usage: ./scripts/export.sh web|android
# Android needs ANDROID_HOME, JAVA_HOME and a keystore in SEEDBORN_KEYSTORE
# (path), SEEDBORN_KEYSTORE_USER and SEEDBORN_KEYSTORE_PASSWORD.
set -euo pipefail
cd "$(dirname "$0")/.."

platform="${1:?Usage: ./scripts/export.sh web|android}"
version="$(sed -n 's/^GODOT_VERSION="\(.*\)"$/\1/p' scripts/godot.sh)"
# Godot keeps its data and its editor settings in one folder on macOS, and in the XDG folders on Linux.
if [[ "$(uname -s)" == Darwin ]]; then
  godot_data="$HOME/Library/Application Support/Godot"
  godot_config="$godot_data"
else
  godot_data="${XDG_DATA_HOME:-$HOME/.local/share}/godot"
  godot_config="${XDG_CONFIG_HOME:-$HOME/.config}/godot"
fi
templates="$godot_data/export_templates/${version/-/.}"

need=(version.txt)
case "$platform" in
  web) need+=(web_nothreads_debug.zip web_nothreads_release.zip); preset="Web"; out="build/web/index.html" ;;
  android) need+=(android_debug.apk android_release.apk); preset="Android"; out="build/android/seedborn.apk" ;;
  *) echo "Unknown platform: $platform" >&2; exit 2 ;;
esac

mkdir -p "$templates"
missing=()
for file in "${need[@]}"; do [[ -f "$templates/$file" ]] || missing+=("$file"); done
if (( ${#missing[@]} )); then
  python3 scripts/install_templates.py "$version" "$templates" "${missing[@]}"
fi

if [[ "$platform" == android ]]; then
  : "${ANDROID_HOME:?ANDROID_HOME must point to the Android SDK}"
  : "${JAVA_HOME:?JAVA_HOME must point to JDK 17}"
  : "${SEEDBORN_KEYSTORE:?SEEDBORN_KEYSTORE must point to the signing keystore}"
  # Godot reads the SDK and JDK from its editor settings, not from the environment.
  settings_dir="$godot_config"
  mkdir -p "$settings_dir"
  # The file name has changed between Godot versions, so write both names.
  minor="$(cut -d. -f1,2 <<<"$version")"
  for settings in "$settings_dir/editor_settings-${minor%%.*}.tres" "$settings_dir/editor_settings-$minor.tres"; do
    if [[ ! -f "$settings" ]] || ! grep -q android_sdk_path "$settings"; then
      printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' \
        "$ANDROID_HOME" "$JAVA_HOME" > "$settings"
    fi
  done
  export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$SEEDBORN_KEYSTORE"
  export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${SEEDBORN_KEYSTORE_USER:?}"
  export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${SEEDBORN_KEYSTORE_PASSWORD:?}"
fi

mkdir -p "$(dirname "$out")"
# The report on the Debug screen names the build from this file. Git ignores it, and it
# goes after the export, so a local run says "build: local".
trap 'rm -f data/build.json' EXIT
printf '{"commit": "%s", "date": "%s"}\n' \
  "$(git rev-parse --short HEAD 2>/dev/null || echo unknown)" "$(date -u '+%Y-%m-%d %H:%M UTC')" > data/build.json
./scripts/godot.sh --headless --path . --import >/dev/null 2>&1 || true
./scripts/godot.sh --headless --path . --export-release "$preset" "$out"
[[ -s "$out" ]] || { echo "Export produced no $out" >&2; exit 1; }
ls -la "$(dirname "$out")"
