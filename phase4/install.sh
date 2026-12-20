#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
clean=$(mktemp -d)
trap 'rm -rf "$clean"' EXIT
export HOME="$clean" NIMBLE_DIR="$clean/.nimble" XDG_CACHE_HOME="$clean/.cache" XDG_CONFIG_HOME="$clean/.config"
nimble --offline install -y
cd "$clean"
nimble --offline list -i | tee packages.txt
grep -i fig packages.txt
cat > hello.nim <<'NIM'
import fig
import fig/ui

var speed = 1.0
game(320, 160, "Installed Fig"):
  background Black
  slider("Speed", speed, 0, 10)
  text("Installed", 10, 90)
  stopGame()
NIM
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy nim c -r hello.nim
