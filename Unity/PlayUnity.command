#!/bin/zsh
set -eu
cd "$(dirname "$0")"
project="$PWD/MinerSimulator"
version=$(awk '/^m_EditorVersion:/ {print $2}' "$project/ProjectSettings/ProjectVersion.txt")
for editor in "$PWD/../.tools/Unity/$version/Unity.app" "/Applications/Unity/Hub/Editor/$version/Unity.app" "$HOME/Applications/Unity/Hub/Editor/$version/Unity.app"; do
  if [[ -x "$editor/Contents/MacOS/Unity" ]]; then
    if [[ "${1:-}" == "--build" ]]; then
      exec "$editor/Contents/MacOS/Unity" -batchmode -nographics -projectPath "$project" -executeMethod Yard.Editor.MineChecks.BuildMac -quit -logFile -
    fi
    if [[ "${1:-}" == "--check" ]]; then
      exec "$editor/Contents/MacOS/Unity" -batchmode -nographics -projectPath "$project" -executeMethod Yard.Editor.MineChecks.Validate -quit -logFile -
    fi
    exec "$editor/Contents/MacOS/Unity" -projectPath "$project" -executeMethod Yard.Editor.MineChecks.Open
  fi
done
echo "Unity Hub에서 에디터 $version 설치 후 다시 실행하세요."
exit 1
