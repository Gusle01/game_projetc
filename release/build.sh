#!/bin/bash
# macOS host, Godot 4.4.1. Export an isolated runtime-only project.
set -euo pipefail
cd "$(dirname "$0")/.."
engine="${GODOT:-$PWD/.tools/Godot.app/Contents/MacOS/Godot}"
"$engine" --version | grep '^4.4.1.stable'
templates="$HOME/Library/Application Support/Godot/export_templates/4.4.1.stable"
out="$PWD/build/0.37.0-rc15.15"
if [ -n "${DEEPYARD_STEAM_APP_ID:-}" ]; then
    [[ "$DEEPYARD_STEAM_APP_ID" =~ ^[1-9][0-9]{0,9}$ ]] && (( DEEPYARD_STEAM_APP_ID < 4294967296 )) || exit 2
    test -f "${GODOTSTEAM_DIR:?Set GODOTSTEAM_DIR to the GodotSteam addon}/godotsteam.gdextension"
    out="$out-steam"
fi
mkdir -p "$out"
stage=$(mktemp -d "${TMPDIR:-/tmp}/deepyard.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/game"
for f in macos.zip windows_release_x86_64.exe; do
    test -f "$templates/$f"
done
for f in *.gd *.gdshader *.res project.godot main.tscn; do
    case "$f" in test.gd|test_*.gd|benchmark*.gd) continue;; esac
    cp "$f" "$stage/game/"
done
for dir in nature workshop settlement; do
    mkdir "$stage/game/$dir"
    cp "$dir"/*.res "$stage/game/$dir/"
    cp "$dir/CREDITS.md" "$stage/$dir-credits.md"
done
if [ -n "${DEEPYARD_STEAM_APP_ID:-}" ]; then
    mkdir -p "$stage/game/addons"
    cp -R "$GODOTSTEAM_DIR" "$stage/game/addons/godotsteam"
    printf '\n[deepyard]\nsteam_app_id=%s\n' "$DEEPYARD_STEAM_APP_ID" >> "$stage/game/project.godot"
fi
cp release/export_presets.cfg "$stage/game/"
cp release/notices.gd "$stage/game/"
cp nature/RenardNoir-LICENSE.txt "$stage/"
cd "$stage"
"$engine" --headless --path game --script notices.gd > "$out/notices.log" 2>&1
grep 'NOTICES PASS' "$out/notices.log"
test -s Godot-notices.txt
rm game/notices.gd
"$engine" --headless --path game --import > "$out/import.log" 2>&1
for platform in macOS Windows; do
    mkdir "$platform"
    suffix=exe
    if [ "$platform" = macOS ]; then suffix=app; fi
    "$engine" --headless --path game --export-release "$platform" "$stage/$platform/DeepYard.$suffix" > "$out/$platform.log" 2>&1
    if grep -E 'ERROR:|SCRIPT ERROR:' "$out/$platform.log" "$out/import.log"; then exit 1; fi
    cp *.txt *.md "$platform/"
    test -e "$platform/DeepYard.$suffix"
    if [ "$platform" = macOS ]; then
        # Stable ASCII paths avoid Unicode normalization differences in the signature.
        bundle="$platform/DeepYard.app/Contents"
        mv "$bundle"/MacOS/* "$bundle/MacOS/DeepYard"
        mv "$bundle"/Resources/*.pck "$bundle/Resources/DeepYard.pck"
        plutil -replace CFBundleExecutable -string DeepYard "$bundle/Info.plist"
        xattr -rd com.apple.FinderInfo "$platform/DeepYard.app" 2>/dev/null || true
        xattr -rd com.apple.ResourceFork "$platform/DeepYard.app" 2>/dev/null || true
        codesign --force --sign - --timestamp=none "$platform/DeepYard.app"
        codesign --verify --verbose=5 --deep --strict "$platform/DeepYard.app"
    else
        test -s "$platform/DeepYard.pck"
    fi
    ditto -c -k --norsrc --noextattr --keepParent "$platform" "$out/DeepYard-$platform.zip"
    unzip -tq "$out/DeepYard-$platform.zip"
done
cd "$out"
shasum -a 256 DeepYard-*.zip > SHA256SUMS
