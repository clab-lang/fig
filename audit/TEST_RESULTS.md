# Regression and validation results

## Automated regression

Release and ASan each passed 40 of 40 tests across 12 programs, with zero failures or skips. The repository default test script also passed all 40 tests. Total compilation time was 45.926 s for release and 15.587 s for ASan. Build caches and concurrent work affect these times.

Each test program was compiled and executed independently with SDL dummy video and audio. The sanitizer pass uses GCC AddressSanitizer with leak detection and Nim useMalloc. Timings below are elapsed execution time, excluding compilation. Compilation times and per-program logs are in [release JSON](raw/tests-release.json), [ASan JSON](raw/tests-asan.json) and [logs](raw/test-logs/).

| Program | Passed | Failed | Skipped | Release s | ASan s |
| --- | ---: | ---: | ---: | ---: | ---: |
| audit_geometry | 2 | 0 | 0 | 0.002 | 0.008 |
| audit_resources | 6 | 0 | 0 | 9.745 | 13.015 |
| display | 5 | 0 | 0 | 0.109 | 0.146 |
| events | 4 | 0 | 0 | 0.096 | 0.147 |
| foundation | 2 | 0 | 0 | 0.196 | 0.270 |
| geometry | 3 | 0 | 0 | 0.095 | 0.144 |
| images | 4 | 0 | 0 | 0.096 | 0.147 |
| input_cycles | 2 | 0 | 0 | 0.088 | 0.146 |
| media | 4 | 0 | 0 | 0.250 | 0.309 |
| sprites | 2 | 0 | 0 | 0.094 | 0.140 |
| stress | 2 | 0 | 0 | 0.104 | 0.161 |
| timing | 4 | 0 | 0 | 0.103 | 0.155 |
| Total | 40 | 0 | 0 | 10.978 | 14.789 |

The suite exercises lifecycle, display and readback, surfaces and textures, drawing and geometry, input and custom events, gamepad discovery and typed events, image round trips and transformations, bulk pixels, timing and fixed steps, sprites and spatial queries, audio and fonts, ownership and malformed resources. Physical controller input remains unverified.

## Coverage

GCC gcov with Nim line directives mapped 930 of 1,126 instrumented Nim source lines to executed code, or 82.59%. The original C and header bridges mapped 181 of 207 lines, or 87.44%. These are instrumented line counts, not percentages of all physical source lines. Generated C, standard library code and vendored headers are excluded. Template expansion and line mappings limit precision. See [coverage data](raw/coverage.json) and [runner output](raw/coverage-tests.log).

## Documentation and native checks

All 28 standalone documentation programs compiled. Twenty-two noninteractive programs also ran successfully. Interactive examples and diagnostic tools were compiled only.

Wayland and X11 native probes used OpenGL on the AMD Radeon RX 9060. They created and resized windows, checked fullscreen flags, read back text and image pixels, and requested VSync. Both reported 800×600 window and pixel sizes after resize. This session did not provide a high-DPI configuration. PulseAudio completed a generated tone. Earlier physical input verification recorded seven controls, a chord and wheel input with zero state mismatches. A user also confirmed visual resizing, text, cursor tracking and audible sound. Controller hardware and IME composition were not physically verified.

Native results are in [Wayland](raw/native-wayland.json), [X11](raw/native-x11.json) and [audio](raw/native-audio.json). VSync request success does not establish display refresh pacing.

The isolated Nimble installation smoke test passed, as did the repository benchmark script and its Pygame companion. Logs are in [install smoke](raw/install-smoke.stdout), [default tests](raw/default-tests.stdout), and [legacy benchmarks](raw/legacy-benchmark.stdout).
