# Phase II reproduction

All commands run from the repository root. Linux, Nim, a C compiler, SDL3 and SDL3_ttf development files are required. The examples use SDL dummy drivers for automated smoke checks.

## Regression and examples

```sh
mkdir -p .build
python3 phase2/run_tests.py .build/phase2-tests
python3 phase2/run_tests.py .build/phase2-tests asan
python3 phase2/run_examples.py .build/phase2-examples /path/to/pygame-python
python3 phase2/check_docs.py .build/phase2-docs
bash phase2/check_install.sh
```

The example runner compiles the 12 Simple and 12 Core programs, then runs them with a Linux SDL event shim that sends a close event after three empty polls. The optional Python interpreter needs Pygame or pygame-ce. The recorded run used pygame-ce 2.5.8 with Python 3.14.10 because the available Pygame 2.6.1 build lacked font and mixer modules. Pygame programs use the standard Pygame API. The installer uses a temporary Nimble directory and removes it afterward. Nimble may initialize its package index.

Regenerate the sample assets and comparison programs with

```sh
python3 phase2/make_assets.py
python3 phase2/generate_comparisons.py
```

Run the comparison programs from the repository root so their asset paths resolve.

## Benchmarks

```sh
mkdir -p .build
nim c -d:release --path:src --out:.build/phase2-bench phase2/bench.nim
nim c -d:release -d:useMalloc --path:src --out:.build/phase2-bench-alloc phase2/bench.nim
cc -shared -fPIC -O2 -std=c11 phase2/alloc_counter.c -o .build/alloc-counter.so
python3 phase2/run_bench.py .build/phase2-bench .build/alloc-counter.so .build/phase2-bench-alloc
python3 phase2/analyze.py
```

Timing requires SDL offscreen OpenGL and uses glFinish after presentation. It does not measure display refresh. The separate allocation run uses glibc interposition. See [the performance report](../PERFORMANCE_COMPARISON.md) for caveats.

## Coverage

```sh
mkdir -p .build/phase2-coverage
nim c --lineDir:on --passC:--coverage --passL:--coverage --path:src \
  --nimcache:$(pwd)/.build/phase2-coverage/cache --out:$(pwd)/.build/phase2-coverage/runner phase2/coverage_runner.nim
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy .build/phase2-coverage/runner
python3 phase2/coverage.py .build/phase2-coverage/cache
```

GCC gcov is required. Use a fresh cache directory for each measurement. Raw results live in `phase2/raw/`.
