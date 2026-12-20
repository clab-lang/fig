#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
clean="$(mktemp -d "${TMPDIR:-/tmp}/fig-phase2-XXXXXX")"
trap 'rm -rf "$clean"' EXIT
nimble --nimbleDir:"$clean/nimble" --offline install -y
pkg="$(find "$clean/nimble/pkgs2" -maxdepth 1 -type d -name 'fig-*' | head -1)"
test -f "$pkg/fig/assets/NotoSans-Regular.ttf"
cat > "$clean/smoke.nim" <<'NIM'
import fig
gameWithFps(64, 64, "Installed", 0):
  background Black
  text("Installed", 0, 0)
  stopGame()
echo "Installed Fig Simple passed"
NIM
(cd "$clean" && SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy \
  nim c -d:release --noNimblePath --path:"$pkg" -r smoke.nim)
