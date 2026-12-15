#!/bin/zsh
cd "$(dirname "$0")" || exit 1
for engine in .tools/Godot.app/Contents/MacOS/Godot /Applications/Godot.app/Contents/MacOS/Godot; do
  if [[ -x "$engine" ]]; then
    exec "$engine" --path .
  fi
done
echo 'Godot 4.4.1에서 project.godot을 열고 F5를 눌러 주세요.'
exit 1
