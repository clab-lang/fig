# Phase III reproduction

Run commands from the repository root. Linux verification used Nim 2.4.2, SDL 3.4.22, SDL3_ttf, Vulkan/RADV and the SDL offscreen video driver. GPU tests require a working SDL GPU backend. The default test script skips GPU tests unless explicitly enabled.

## Tests and examples

~~~sh
python3 phase3/run_tests.py /tmp/fig_phase3_tests
python3 phase3/run_tests.py /tmp/fig_phase3_tests asan
python3 phase3/check_docs.py /tmp/fig_phase3_docs
python3 phase3/check_examples.py /tmp/fig_phase3_examples
bash phase3/check_install.sh
~~~

The test runner uses dummy video for CPU/UI tests and offscreen video for GPU tests. The sanitizer runner disables leak detection only for GPU tests because the driver may retain allocations. It still checks memory accesses. On a desktop, run the showcase with

~~~sh
nim c -d:release --path:src -r examples/phase3/particle_showcase.nim
~~~

The showcase opens separate control and GPU windows. Arrow keys pan the camera when UI keyboard focus is clear. Escape or closing either window exits. Run examples from the repository root so shader paths resolve.

## Shaders

The checked-in binaries need no compiler to run. Rebuild with glslangValidator and SPIRV-Tools installed.

~~~sh
python3 phase3/compile_shaders.py
~~~

## Measurements

~~~sh
python3 phase3/run_ui_bench.py /tmp/fig_ui_bench
python3 phase3/run_gpu_bench.py /tmp/fig_gpu_bench
python3 phase3/run_shader_bench.py /tmp/fig_shader_bench
python3 phase3/run_regression.py /tmp/fig_regression
python3 phase3/check_regression_noise.py /tmp/fig_regression
python3 phase3/check_headless_pinned.py /tmp/fig_regression
python3 phase3/run_alloc_regression.py /tmp/fig_regression
~~~

The regression runner needs Git history containing commit 781ac03. It extracts the baseline into the supplied temporary directory. Timing is completed wall time, not a hardware timestamp. The allocation diagnostic uses glibc interposition. GPU memory is not available through the portable SDL API.

## Coverage

~~~sh
mkdir -p /tmp/fig_phase3_coverage
nim c --lineDir:on --passC:--coverage --passL:--coverage --path:src \
  --nimcache:/tmp/fig_phase3_coverage/cache --out:/tmp/fig_phase3_coverage/runner phase3/coverage_runner.nim
SDL_VIDEODRIVER=offscreen SDL_AUDIODRIVER=dummy /tmp/fig_phase3_coverage/runner
python3 phase2/coverage.py /tmp/fig_phase3_coverage/cache phase3/raw/coverage.json
python3 phase3/write_reports.py
~~~

Use a fresh coverage cache and GCC gcov. Report generation uses the saved raw results. It does not rerun tests or benchmarks.
