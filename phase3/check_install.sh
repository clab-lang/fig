#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d "${TMPDIR:-/tmp}/fig-phase3-install-XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
nimble --nimbleDir:"$tmp/nimble" --offline install -y
pkg="$(find "$tmp/nimble/pkgs2" -maxdepth 1 -type d -name 'fig-0.3.0-*' | head -1)"
test -f "$pkg/fig/shader_assets/fullscreen.vert.spv"
test -f "$pkg/fig/shader_assets/effects.frag.spv"
test -f "$pkg/fig/gpu_bridge.h"
cat > "$tmp/install_smoke.nim" <<'NIM'
import fig/ui
import fig/gpu
import fig/shaders

proc main() =
  let controls = initUi()
  controls.close()
  let device = initGpu()
  defer: device.close()
  let effects = device.initEffects()
  defer: effects.close()
  echo "Installed modules passed"
main()
NIM
(cd "$tmp" && SDL_VIDEODRIVER=offscreen SDL_AUDIODRIVER=dummy \
  nim c -d:release --noNimblePath --path:"$pkg" -r install_smoke.nim)
