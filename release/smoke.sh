#!/bin/bash
# macOS packaging gate. Windows executable still needs a native play test.
set -eo pipefail
cd "$(dirname "$0")/../build/0.37.0-rc15.28${DEEPYARD_STEAM_APP_ID:+-steam}"
out=$PWD
script="$PWD/../../release/playtest.gd"
shasum -a 256 -c SHA256SUMS
stage=$(mktemp -d "${TMPDIR:-/tmp}/deepyard-smoke.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
for platform in macOS Windows; do
    ditto -x -k "DeepYard-$platform.zip" "$stage"
    test -s "$stage/$platform/Godot-notices.txt"
done
cd "$stage"
file Windows/DeepYard.exe | grep -E 'PE32.*x86-64'
app="$stage/macOS/DeepYard.app"
codesign --verify --deep --strict "$app"
bin="$app/Contents/MacOS/DeepYard"
file "$bin" | grep 'universal binary'
# Use an isolated, unsaved expedition with a real Forward+ window.
for platform in macOS Windows; do
    args=()
    if [ "$platform" = Windows ]; then args=(--main-pack "$stage/Windows/DeepYard.pck"); fi
    log="$out/smoke-$platform.log"
    "$bin" --verbose --audio-driver Dummy --position 5000,5000 --script "$script" --quit-after 420 "${args[@]}" >"$log" 2>&1
    if grep -E 'ERROR:|SCRIPT ERROR:|FATAL:|ObjectDB instances leaked' "$log"; then exit 1; fi
    grep -E 'Forward\+|Forward Plus' "$log"
    grep "PACKAGED PLAY PASS" "$log"
    echo "$platform resources PASS"
done
