# Phase V macOS validation

## Scope and starting point

Repository https://github.com/clab-lang/fig, default branch `main`, starting commit `41fc125353f13168464c5c399e2e1b9f36542b55` (tag `v0.4.0`). The README, Nimble manifest, MIT license, SDL bindings, examples, tests and history identify the Nim/SDL3 library. Work is on `macos-native-compat`. No push, merge, release or tag was performed.

## Environment

Physical Apple M4 MacBook Air, 16 GiB unified memory, Retina display. macOS 26.5.1 (25F80), arm64. Xcode 26.6 (17F113), Command Line Tools available through Xcode. Homebrew 7.0.21, Nim 2.4.4 arm64, Nimble 0.28.1, SDL 3.4.22 and SDL_ttf 3.2.2. Native application binaries were verified as Mach-O arm64. Shader regeneration used SPIRV-Cross, glslang, SPIRV-Tools and SDL_shadercross.

Disk space was initially critically low. Homebrew cleanup, removal of a staged VS Code update cache and npm cache cleanup made about 2.1 GiB available at the last check. Installed development tools and personal documents were retained.

## Findings and changes

- PASS Native compilation initially failed with `fatal error: 'SDL3/SDL.h' file not found`. macOS builds now obtain SDL include and library paths from pkg-config.
- PASS Retina renderer output uses physical pixels. Fig now applies window pixel density to the renderer, updates it after presentation and exposes coordinate conversions. A regression test covers logical presentation and coordinate round trips. Pixel assertions use the actual drawable size.
- PASS Metal does not accept the Vulkan SPIR-V shaders. The default macOS GPU format is MSL source. File loaders use MSL sidecars when SPIR-V is unsupported. Bundled effects have native MSL assets. The conversion helper supplies buffer lengths required by translated compute shaders. No CPU fallback is used.
- PASS Metal upload row stride required the destination width. Native pixel readback tests cover the corrected upload.
- PASS Peak RSS units differ on macOS and Linux. The benchmark helper normalizes them to KiB.

## Automated validation

| Item | Result | Evidence |
| --- | --- | --- |
| Debug CPU, UI, simulation and resource tests | PASS | 64 checks, `bash scripts/test.sh` |
| Native Metal compute and graphics | PASS | 19 checks across GPU and shader suites run separately with `SDL_VIDEODRIVER=cocoa` and dummy audio |
| AddressSanitizer CPU and Metal | PASS | AddressSanitizer checked memory accesses; leak detection disabled for driver allocations |
| Simple examples | PASS | 13 examples, `bash scripts/examples.sh` |
| Phase III GPU and UI examples | PASS | 6 examples, `bash phase5/examples.sh` |
| Documentation examples | PASS | `python3 phase5/docs.py`, 61 blocks |
| Isolated Nimble installation | PASS | `bash scripts/install-smoke.sh` and `bash phase5/install_metal.sh`; independent temporary projects |
| Release suite | PASS | All CPU tests and both Metal suites compiled and executed in release mode |
| Linux regression | BLOCKED | No Docker, Podman, Colima or Linux VM available. Linux code paths and existing CI were reviewed; remote CI was not run. |
| macOS CI | BLOCKED | Workflow verifies arm64 and dependencies. Remote execution requires a push or pull request. |

## Live desktop

| Test | Result | Evidence |
| --- | --- | --- |
| A Basic rendering | PASS | Visible native shapes, text, transparent rotating texture and movement, `desktop.png` |
| B Interactive input | PASS | Native keyboard movement and on-screen input; user confirmed mouse and scroll interaction |
| C Window lifecycle | PASS | Resized the Metal window, entered and exited fullscreen, minimized and returned after switching to Finder, closed via native controls; multiple launches |
| D UI | PASS | User confirmed sliders, checkbox, dropdown, text and scrolling; Metal selector visibly opened and closed |
| E Audio | PASS | User confirmed audible loop and stop; WAV and resource tests passed. Volume control exercised through fixture |
| F Metal | PASS | Visible particle showcase, native Metal compute and effect readback, `metal.png` |
| G Ecosystem | PASS | Eden was unavailable. Independent fixture ran visibly with evolving swimmers and food, `ecosystem.png` |
| H Stability | PASS | 930-second visible run exited cleanly. 185 interval samples, median approximately 60 FPS, range 55.69–60.02 FPS. Median CPU 16.3%, range 5.9–22.2%. RSS 104192–106352 KiB, end minus start 1456 KiB. No crash observed. No thermal sensor measurement was taken. |

Evidence files in the accompanying `fig-validation` directory include screenshots, `desktop.log`, `process.csv` and `frame-intervals.csv`. Frame interval means are derived from the logged FPS. The on-screen graph also displayed recent frame times. Audio was confirmed by the user before the Retina scale correction. Subsequent visual checks used the corrected build.

## Native Metal

PASS SDL selected the `metal` backend. Compute tests exercised vector operations, matrix multiplication, reduction, particles, cellular automata, partial groups, repeated submissions and readback. Graphics tests exercised effects, render targets, presentation, shared UI and clipping. `phase5/metal_native.nim` independently verifies identity readback and prints the backend. The particle showcase visibly rendered 4,000 GPU particles.

## Performance

PASS. Release builds, Nim 2.4.4 ORC, native arm64, SDL Metal. Three alternating layer trials, 30 warmup frames and 120 measured frames per trial. GPU compute waits for a fence. UI and GPU use the same warmup and approximately 120 samples. Rendering includes presentation and compositor scheduling, so wall times vary. The table shows the largest tested size for each workload. Full results and peak RSS for every size are in [the summary](results/m4-summary.json).

| Workload | Layer | Size | Median ms | P95 ms | Peak MiB |
| --- | --- | ---: | ---: | ---: | ---: |
| empty | core | 1000 | 8.1819 | 17.4107 | 87.6 |
| empty | simple | 1000 | 3.6464 | 17.3810 | 87.5 |
| rect | core | 10000 | 8.7911 | 15.6125 | 95.5 |
| rect | simple | 10000 | 4.0351 | 15.2319 | 94.0 |
| batch | core | 10000 | 7.9806 | 16.5114 | 94.5 |
| batch | simple | 10000 | 3.4676 | 16.7485 | 94.5 |
| circle | core | 10000 | 9.3300 | 9.8548 | 134.8 |
| circle | simple | 10000 | 9.6966 | 10.1863 | 134.1 |
| texture | core | 10000 | 7.2747 | 15.6900 | 96.3 |
| texture | simple | 10000 | 3.9045 | 15.4144 | 97.9 |
| text | core | 1000 | 6.9445 | 16.9970 | 90.2 |
| text | simple | 1000 | 3.9742 | 16.9269 | 91.9 |
| fixed | core | 1000 | 8.0325 | 17.3162 | 87.3 |
| fixed | simple | 1000 | 3.6035 | 17.2627 | 87.3 |
| headless | core | 10000 | 0.0131 | 0.0133 | 17.2 |
| headless | simple | 10000 | 0.0131 | 0.0135 | 17.1 |
| ui | metal | 1000 | 20.2715 | 22.5231 | 139.0 |
| gpu_compute | metal | 1000000 | 0.7891 | 2.7242 | 70.5 |

The largest tested size with P95 at or below 16.67 ms is the measured 60 FPS candidate. For Simple, this was 10,000 rectangles, 10,000 circles, 10,000 textures and 100 UI buttons. No tested Simple batch size met the strict P95 cutoff. For Core, 10,000 batched rectangles also met it. The empty and text cases missed the cutoff in some trials due to presentation scheduling. Headless and compute times are not display frame rates.

Process CPU time per frame gives a less compositor-sensitive layer comparison. At the largest tested sizes, Simple relative to Core was approximately +5.8% rectangles, −3.6% batches, +3.4% circles, +8.1% textures, +18.3% text and +1.9% fixed simulation. Text adds about 0.16 ms per 1,000 draws. Simple performs a font and text-cache lookup while Core blits a prebuilt texture. Texture draws also validate ownership and apply transforms. The headless difference was about 0.002 ms per 10,000 updates, where timing noise is significant. The 5% historical target is not met for every case. These results do not establish a general overhead bound.

Reproduce with `python3 phase5/bench.py` on a graphical Apple Silicon session. Raw frame samples are in `.build/macos-bench/raw.json`. GPU device details are in the raw samples. No Linux hardware comparison was made.

## Installation and limitations

Install Xcode Command Line Tools and native Homebrew packages with `brew install nim pkgconf sdl3 sdl3_ttf`. Run `nimble install -y` from the checkout, then compile a program importing `fig`. See [macOS setup](../docs/macos.md) for Hello Fig, Retina coordinates, MSL regeneration and troubleshooting.

Intel macOS and Windows are unverified. IME composition was not independently verified. The Linux and macOS CI jobs have not been run remotely for this branch. GPU and audio results depend on the machine's available desktop drivers.

## Git

The final commit is made on `macos-native-compat`. Use `git rev-parse HEAD` for its identifier and `git status --short` to verify the clean working tree. The accompanying validation evidence records the resulting hash.
