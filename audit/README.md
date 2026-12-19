# Fig audit reproduction

Read [FINAL_REPORT.md](FINAL_REPORT.md) first. All performance programs use Nim release builds with ORC. The raw files preserve per-frame timings and individual runs.

From the repository root, on Linux with Nim, SDL3 and SDL3_ttf development files installed

```sh
bash audit/build.sh .build/audit-bin
python3 audit/run.py .build/audit-bin render
python3 audit/run.py .build/audit-bin spatial
python3 audit/run.py .build/audit-bin simulation
python3 audit/refine.py .build/audit-bin
python3 audit/refine_mixed.py .build/audit-bin
python3 audit/validate_boundaries.py .build/audit-bin
python3 audit/run_tests.py .build/audit-tests
python3 audit/run_tests.py .build/audit-tests asan
python3 audit/check_docs.py .build/audit-docs
python3 audit/analyze.py
```

The rendering suite uses SDL offscreen OpenGL. Set FIG_GPU_BUSY_PATH to the matching DRM device's gpu_busy_percent on another machine. GPU busy readings are system-wide. The spatial suite includes one million sprites and can use substantial RAM. The comparison requires a Python environment with Pygame 2.6.1.

```sh
python3 audit/run_compare.py .build/audit-bin/fig-audit-compare /path/to/venv/bin/python
.build/audit-bin/fig-audit-stability 900 > audit/raw/stability.csv
```

For coverage, compile audit/src/coverage_runner.nim with --lineDir:on --passC:--coverage --passL:--coverage and a fresh --nimcache directory. Run it with SDL_VIDEODRIVER=dummy and SDL_AUDIODRIVER=dummy, then run `python3 audit/coverage.py /path/to/nimcache`. GCC gcov is required.

Native probes open a window and briefly request fullscreen. Run fig-audit-native from the checkout root with SDL_VIDEODRIVER=wayland or x11 and the appropriate desktop session environment. Run fig-audit-audio with the desired audio driver for a short audible tone. The recorded native tests used the active user's session.

The preopt and pregeometry raw files are historical or partial runs. Use the unqualified render, spatial, simulation and stability files for final results.

The legacy event, pixel and resource microbenchmarks can also be run with nim c -d:release --path:src -r benchmarks/suite.nim using dummy SDL drivers.

Regenerate the public callable signature catalog and source inventory with python3 audit/inventory.py.
