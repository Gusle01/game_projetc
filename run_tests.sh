#!/bin/sh
# Run from any directory. Godot may exit successfully on a script assertion.
set -eu
cd "$(dirname "$0")"
engine=${GODOT:-godot}
if [ -z "${GODOT:-}" ] && [ -x .tools/Godot.app/Contents/MacOS/Godot ]; then
    engine=.tools/Godot.app/Contents/MacOS/Godot
fi
log=$(mktemp)
trap 'rm -f "$log"' EXIT
failed=0
for script in test.gd test_*.gd benchmark_tunnel.gd; do
    printf '%-26s' "$script"
    if "$engine" --headless --script "$script" --fixed-fps 60 --quit-after 23000 >"$log" 2>&1 &&
        grep -Eq '(^| )PASS$' "$log" && ! grep -Eq 'ERROR:|SCRIPT ERROR:' "$log"; then
        echo PASS
    else
        echo FAIL
        head -n 25 "$log"
        failed=1
    fi
done
exit "$failed"
