#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p phase4/raw .build/iv
for task in run_ui_bench run_gpu_bench run_shader_bench run_regression run_alloc_regression; do
  python3 phase4/run.py "$task" .build/iv
done
sed 's|phase2/raw/bench.jsonl|phase4/raw/layers.jsonl|' phase2/run_bench.py >.build/layers.py
python3 .build/layers.py .build/iv/after .build/iv/alloc-counter.so .build/iv/after_alloc
