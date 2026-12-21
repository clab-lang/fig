#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d "${TMPDIR:-/tmp}/fig-macos-install-XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
nimble --nimbleDir:"$tmp/nimble" --offline install -y
mkdir "$tmp/project"
cat > "$tmp/project/smoke.nimble" <<'NIMBLE'
version = "0.1.0"
author = "Fig validation"
description = "Independent Fig installation check"
license = "MIT"
requires "nim >= 2.0.0", "fig == 0.4.0"
NIMBLE
cat > "$tmp/project/smoke.nim" <<'NIM'
import fig
import fig/gpu
import fig/shaders
proc main() =
  initialize(headless=true)
  let surface = newSurface(2,2)
  surface.fill(Green)
  doAssert surface.pixel(0,0) == Green
  surface.close()
  shutdown()
  let d = initGpu()
  defer: d.close()
  let effects = d.initEffects()
  defer: effects.close()
  doAssert d.backend() == "metal"
  echo "Installed Fig Metal passed"
main()
NIM
cd "$tmp/project"
nimble --nimbleDir:"$tmp/nimble" --offline c -d:release --nimcache:"$tmp/cache" -r smoke.nim
