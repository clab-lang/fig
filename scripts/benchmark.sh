#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
export SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-dummy}"
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-dummy}"
for name in suite memory cpu_rects; do
  nim c -d:release --path:src --out:".build/$name" "benchmarks/$name.nim"
done
.build/suite
for n in 100 1000 10000 100000; do .build/memory "$n" | tail -1; done
.build/cpu_rects
