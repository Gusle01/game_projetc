#!/bin/zsh
set -eu
cd "$(dirname "$0")"
app="$PWD/MinerSimulator/Builds/MinerSimulator.app"
if [[ ! -d "$app" ]]; then
  ./PlayUnity.command --build
fi
open "$app"
