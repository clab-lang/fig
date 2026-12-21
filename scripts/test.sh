#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
export SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-dummy}"
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-dummy}"
for file in tests/*.nim; do
  case "$file" in
    tests/windows_handle_regression.nim)
      if [[ "${FIG_TEST_SDL_HANDLES:-0}" != 1 ]]; then
        echo "Skipping $file (set FIG_TEST_SDL_HANDLES=1 to check native Windows handles)"
        continue
      fi ;;
    tests/gpu_phase3.nim|tests/shaders_phase3.nim)
      if [[ "${FIG_TEST_GPU:-0}" != 1 ]]; then
        echo "Skipping $file (set FIG_TEST_GPU=1 with a GPU-capable video driver)"
        continue
      fi ;;
  esac
  nim c -r --path:src --out:".build/$(basename "${file%.nim}")" "$file"
done
