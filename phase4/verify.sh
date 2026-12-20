#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/iv phase4/raw
python3 phase4/run.py run_tests .build/iv
python3 phase4/run.py run_tests .build/iv asan
python3 phase4/run.py check_examples .build/iv/examples
cache=$(mktemp -d .build/iv/cov-XXXXXX)
nim c --lineDir:on --passC:--coverage --passL:--coverage --path:src --nimcache:"$cache" --out:.build/iv/runner phase3/coverage_runner.nim
SDL_VIDEODRIVER=offscreen SDL_AUDIODRIVER=dummy .build/iv/runner
python3 phase2/coverage.py "$cache" phase4/raw/coverage.json
