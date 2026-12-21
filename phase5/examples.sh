#!/usr/bin/env bash
# Run the Phase III GPU and UI examples on the native macOS drivers.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/macos-examples
flags=$(pkg-config --cflags --libs sdl3)
clang -dynamiclib phase5/smoke_events.c $flags -o .build/macos-examples/smoke.dylib
shim="$PWD/.build/macos-examples/smoke.dylib"
for source in examples/phase3/*.nim; do
  name=$(basename "${source%.nim}")
  nim c -d:release --path:src --nimcache:"$PWD/.build/macos-examples/cache" \
    --out:".build/macos-examples/$name" "$source"
  SDL_VIDEODRIVER=cocoa SDL_AUDIODRIVER=dummy DYLD_INSERT_LIBRARIES="$shim" \
    ".build/macos-examples/$name"
done
