#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:-$(pwd)/.build/audit-bin}"
mkdir -p "$out"
out="$(realpath "$out")"
for name in render spatial simulation stability native_probe audio_probe compare group_update; do
  case "$name" in native_probe) dest=native;; audio_probe) dest=audio;; group_update) dest=group-update;; *) dest="$name";; esac
  nim c -d:release --path:src --out:"$out/fig-audit-$dest" "audit/src/$name.nim"
done
echo "$out"
