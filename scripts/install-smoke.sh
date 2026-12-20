#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
clean="$(mktemp -d "${TMPDIR:-/tmp}/fig-install-XXXXXX")"
trap 'rm -rf "$clean"' EXIT
nimble --nimbleDir:"$clean/nimble" --offline install -y
pkg="$(find "$clean/nimble/pkgs2" -maxdepth 1 -type d -name 'fig-*' | head -1)"
test -n "$pkg"
cat > "$clean/smoke.nim" <<'NIM'
import fig
initialize(headless=true)
let s = newSurface(3,3)
s.fill(Green)
doAssert s.pixel(0,0) == Green
s.close()
shutdown()
echo "Installed Fig smoke passed"
NIM
(cd "$clean" && nim c -d:release --noNimblePath --path:"$pkg" -r smoke.nim)
