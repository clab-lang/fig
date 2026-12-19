#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
export SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-dummy}"
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-dummy}"
for file in examples/*.nim; do
  name="$(basename "${file%.nim}")"
  [[ "$name" == support ]] && continue
  nim c -d:release --path:src --out:".build/example-$name" "$file"
  ".build/example-$name" --frames:3
done
