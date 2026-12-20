#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 phase4/run.py run_regression .build/iv
python3 phase4/run.py run_alloc_regression .build/iv
sed 's|phase2/raw/bench.jsonl|phase4/raw/layers.jsonl|' phase2/run_bench.py >.build/layers.py
python3 .build/layers.py .build/iv/after .build/iv/alloc-counter.so .build/iv/after_alloc
