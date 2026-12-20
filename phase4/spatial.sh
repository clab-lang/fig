#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/iv phase4/raw
nim c -d:release --path:src --out:.build/iv/spatial audit/src/spatial.nim
for repeat in 1 2 3; do
  for pattern in uniform clustered; do
    .build/iv/spatial 10000 "$pattern" 64
  done
done >phase4/raw/spatial.jsonl
