#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
export SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-dummy}"
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-dummy}"
for file in tests/*.nim; do
  case "$file" in
    tests/gpu_phase3.nim|tests/shaders_phase3.nim|tests/mesh3d_gpu.nim)
      if [[ "${FIG_TEST_GPU:-0}" != 1 ]]; then
        echo "Skipping $file (set FIG_TEST_GPU=1 with a GPU-capable video driver)"
        continue
      fi ;;
  esac
  nim c -r --path:src --out:".build/$(basename "${file%.nim}")" "$file"
done
