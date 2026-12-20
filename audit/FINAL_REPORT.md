# Fig final engineering audit

## Executive summary

Fig is ready for downstream prototyping with limits on large workloads. The library contains 1,133 original Nim source lines in 12 files. The project contains 2,435 authored Nim lines outside the audit, including 469 test lines. The non-audit documentation contains 517 lines. The API inventory identifies 149 callable declarations across 121 distinct names.

Release, AddressSanitizer and the default test script each passed 40 of 40 tests across 12 programs, with zero failures or skips. The isolated Nimble installation smoke test also passed. Mapped Nim coverage was 82.59%. All 28 standalone documentation programs compiled, and 22 noninteractive programs ran. The 15-minute stability result is summarized below.

- Highest measured 60 FPS rendering estimate was 118,750 simple lines. Filled circles passed at 4,750, batched rectangles at 37,500 and textured sprites at 17,500.
- The synthetic headless simulation passed the short-run 60 TPS budget at 32,500 agents. The rendered version passed at 18,437. At 10,000 agents headless throughput was about 3.26 million updates/s. The highest measured update rate was 5.40 million/s at 100 agents, where timing overhead matters.
- Peak benchmark process RSS was 498,080 KiB, about 486 MiB, in the 250,000-circle rendering case.
- Fig was faster in every measured non-memory CPU-surface comparison against Pygame 2.6.1. At 100,000 rectangles the median was 3.193 ms versus 24.014 ms. The comparison does not measure GPU rendering and implementation differences matter.
- No outstanding automated test failures. Physical controller, IME composition, high-DPI scaling, Windows and macOS remain unverified. Long audio is copied per voice, text drawing allocates temporary resources, and spatial rebuilds become expensive at scale.

Additional 300-frame or 300-tick confirmation runs passed for lines, batched rectangles and both simulation modes at their reported boundaries.

The 60 Hz boundaries use P95 completed frame or tick time of at most 16.667 ms. They are short-run observations, not guaranteed sustained maxima. The [benchmark tables](BENCHMARKS.md) include passing and failing probes, frame percentiles, CPU submission time, CPU and sampled GPU utilization, and memory.

## Repository and environment

The audit began from a clean working tree at commit `2b98a98`. The local audit commit contains targeted sprite fixes, tests, documentation and raw measurements. No publication was performed.

Source counts exclude generated files, vendored stb headers and build artifacts. Tests, examples, benchmark programs and tools are counted separately in [inventory.json](raw/inventory.json). The checkout was approximately 6.2 MiB including Git and ignored build files during the audit. The visible source and audit files are about 2 MiB excluding Git and ignored files. Exact byte counts depend on the checkout and commit state.

The machine ran CachyOS Linux x86_64 on a Ryzen 7 8700F, 8 cores and 16 threads. Nim 2.4.2, Nimble 0.26.2 and GCC 16.2.1 were used. Performance builds used Nim release mode and ORC. SDL 3.4.22 and SDL3_ttf 3.2.2 were dynamically linked. SDL3_ttf pulls in FreeType and HarfBuzz, with further platform libraries recorded in [ldd](raw/ldd.txt). Fig also uses vendored stb image codecs and Nim's standard library. SDL drivers load additional platform and graphics libraries at runtime. See [environment](raw/environment.txt).

Offscreen OpenGL rendering used the AMD Radeon RX 580 with Mesa 26.3.2. Native Wayland and X11 used the AMD Radeon RX 9060. Native probes verified window creation, resizing, fullscreen flags, text and texture readback, and VSync requests. PulseAudio played a tone to completion. Earlier physical keyboard, mouse and wheel checks passed with zero recorded state mismatches. The current display was 1×. Actual refresh pacing, high-DPI scaling, gamepad hardware and IME composition were not verified.

## Reliability and repairs

The first sprite fix avoids rebuilding the membership hash set on every group update when no sprites have died. In a 20-update batch at 100,000 sprites, time fell from 34.697 to 7.374 ms. At 250,000 it fell from 125.727 to 19.207 ms. These are individual batch measurements, not confidence intervals. [Before](raw/group-before.jsonl) and [after](raw/group-after.jsonl) are preserved.

The second fix corrects outward rounding of fractional sprite bounds and uses floating-point extents for sprite collision. A new regression test failed before the fix and passed afterward. Spatial queries retain conservative integer bounds. [Before](raw/geometry-before.log) and [after](raw/geometry-after.log) show the result.

The suite also exercised malformed images, missing files, large textures, repeated lifecycle operations, ownership errors and exception cleanup. ASan with leak detection reported no diagnostics in the tested programs. Valgrind could not start because loader debug symbols were unavailable. These checks cannot rule out all leaks or driver problems.

The final sustained run completed 900.017 seconds and 54,001 ticks without a crash. Its 90 samples stayed between 59.996 and 60.004 TPS. RSS remained 9,444 KiB. This validates the 1,000-sprite stress fixture, not the maximum population. See [resource audit](RESOURCE_AUDIT.md).

## Performance and limitations

The legacy dummy-driver microbenchmark measured 97.674 ms for 100,000 individual custom-event round trips and 5.712 ms when posting in batches of 256. A 100,000-pixel locked write took 0.120 ms. These CPU microbenchmarks are separate from GPU rendering. Raw results are in [existing-suite-dummy.csv](raw/existing-suite-dummy.csv).

The spatial suite validated 3,888 queries against brute force across uniform and clustered distributions, cell sizes 16, 64 and 256, and populations through one million. At one million uniform sprites with cell size 64, mean indexed query latency was about 45.5 µs. Clustered queries took about 396.8 µs. Rebuild explicitly after movement. The query implementation allocates results and deduplication sets.

The simulation fixture uses fixed seed 8128 and matching checksums for rendered and headless modes. It includes per-agent queries, collision checks, movement decisions and energy updates. It excludes neural networks, reproduction and application logic. The [Eden assessment](EDEN_READINESS.md) identifies practical constraints and recommendations.

Rendering timings include presentation and glFinish, which waits for completed GPU work. Submission times may contain driver waits. GPU busy readings are system-wide and sampled at 50 ms, so short cases have limited precision. The machine was shared with a desktop and background processes. Native VSync requests succeeded, but the timing did not establish physical display refresh pacing. Pygame comparisons used CPU surfaces, Python 3.14.10, SDL 2.32.76 and Pygame 2.6.1. Window initialization performs different work in the two libraries. See [comparison details](PYGAME_COMPARISON.md).

## Original development phases

| Phase | Status |
| --- | --- |
| 0 Foundation | Implemented and verified on Linux |
| 1 Display and surfaces | Implemented and verified on Wayland and X11, high-DPI unverified |
| 2 Events and input | Automated and physical keyboard/mouse verified, controller and IME unverified |
| 3 Drawing and geometry | Implemented and regression tested |
| 4 Images and transformations | PNG, JPEG, BMP and transformations tested |
| 5 Timing and loops | Fixed steps, timers and frame limiting tested |
| 6 Sprites and collisions | Tested, fractional bounds repaired |
| 7 Audio and fonts | WAV playback, mixing, Unicode font rendering tested |
| 8 Performance and reliability | Benchmarks, sanitizers and sustained workload executed |
| 9 Documentation and examples | Standalone examples compiled and noninteractive examples ran |
| 10 Release readiness | Local package and release candidate prepared, platform gaps remain |

## Running Fig

Install Nim, SDL3 and SDL3_ttf development libraries, then build from the repository root. The package declares Nim 2.0 or newer. This audit verified Nim 2.4.2.

```sh
nim c -d:release --path:src -r examples/hello.nim
```

A minimal application follows.

```nim
import fig

initialize()
let window = setMode(800, 600, "Hello Fig")
var input: Input
while not input.quitRequested:
  input.beginFrame()
  var event: Event
  while pollEvent(event): input.update(event)
  window.fill(Black)
  draw.circle(window, Red, vec2(100, 100), 20, true)
  window.flip()
window.close()
shutdown()
```

See [reproduction instructions](README.md), [test results](TEST_RESULTS.md), [resource audit](RESOURCE_AUDIT.md) and [API audit](API_AUDIT.md). No Eden implementation was added.
