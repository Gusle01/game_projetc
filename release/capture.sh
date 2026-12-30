#!/bin/bash
# Capture in an isolated directory. No Steam connection, saves or real mine slots.
set -euo pipefail
cd "$(dirname "$0")/.."
engine="${GODOT:-$PWD/.tools/Godot.app/Contents/MacOS/Godot}"
ff="${FFMPEG:-ffmpeg}"
command -v "$ff" >/dev/null
stage=$(mktemp -d "$PWD/.tools/capture.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
for dir in .godot nature settlement workshop; do ln -s "$PWD/$dir" "$stage/$dir"; done
cp *.res *.gd *.gdshader main.tscn project.godot release/capture.gd "$stage/"
out="$PWD/build/0.37.0-rc15.37"
mkdir -p "$out/Store"
"$engine" --path "$stage" --script capture.gd --resolution 1920x1080 --write-movie "$stage/play.avi" --disable-render-loop --position 5000,5000 --fixed-fps 30 --quit-after 1150 >"$out/capture.log" 2>&1
if grep -E 'ERROR:|SCRIPT ERROR:' "$out/capture.log"; then exit 1; fi
test -f "$stage/route.png"
"$ff" -y -loglevel error -ss 0.2 -i "$stage/play.avi" -t 31.75 \
    -vf 'scale=out_range=tv,format=yuv420p,fade=t=in:st=0:d=0.35,fade=t=out:st=31.25:d=0.5' \
    -af 'volume=9dB,alimiter=limit=0.89:level=false,afade=t=in:st=0:d=0.3,afade=t=out:st=31:d=0.7' \
    -c:v libx264 -preset fast -crf 17 -c:a aac -b:a 192k -movflags +faststart "$stage/DeepYard-RC15.37.mp4"
mv "$stage/DeepYard-RC15.37.mp4" "$out/Store/"
cp "$stage/yard66.png" "$out/Store/01-village.png"
cp "$stage/strike140.png" "$out/Store/02-diamond.png"
cp "$stage/cave0-66.png" "$out/Store/03-jade.png"
cp "$stage/diamond.png" "$out/Store/04-inspection.png"
cp "$stage/market.png" "$out/Store/05-market.png"
cp "$stage/cave8-66.png" "$out/Store/06-lava.png"
ditto -c -k --norsrc --noextattr --keepParent "$out/Store" "$out/Store-RC15.37.zip"
unzip -tq "$out/Store-RC15.37.zip"
