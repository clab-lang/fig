# Verification

This is the historical phase verification record. For current measurements and platform limitations, see [the final audit](../audit/FINAL_REPORT.md).

Linux x86_64, CachyOS. Nim 2.4.2, Nimble 0.26.2, SDL 3.4.22. No graphical session is available in the shell. Automated window checks use SDL's dummy video driver.

## Phase 0

Foundation tests passed (2 tests). The example initialized SDL and shut down successfully with SDL_VIDEODRIVER=dummy. An initial run without the dummy driver failed with “No available video device”. The official Nim package registry was checked on 2026-12-19 and contained no exact case-insensitive fig entry. Availability can change.

## Phase 1

Five total tests passed, including surface clipping, blitting, pixel reads and writes, texture ownership and automatic cleanup. The hidden-window hello example rendered and presented using the dummy driver. Physical display, high-DPI, fullscreen and GPU behavior remain unverified.

## Phase 2

Eight cumulative tests passed, including synthetic key transitions, custom events and gamepad discovery. Hello and input examples compiled and ran for three frames with the dummy driver. Physical keyboard, mouse, IME and controller input remain unverified.

## Phase 3

Eleven cumulative tests passed. The drawing example ran for three dummy-driver frames. A test rendered 1,000 circles. Visual inspection on a physical display remains outstanding.

## Phase 4

Fourteen cumulative tests passed, including PNG, JPEG and BMP round trips, pixel access and transformations. The transformations example ran for three dummy-driver frames.

## Phase 5

Eighteen cumulative tests passed. Fixed timestep, timer scheduling, frame limiting and headless mode were exercised. The headless timing example ran successfully. The limiter test measured a minimum elapsed time of 8 ms for a 10 ms target.

## Phase 6

Twenty cumulative tests passed. The sprite dodge example compiled and ran for three dummy-driver frames. Mask collisions, group updates and spatial queries were tested.

## Phase 7

Twenty-three cumulative tests passed, including Unicode font rendering and audio channel controls with SDL's dummy audio driver. Audio playground and text examples ran for three dummy-driver frames. Audible output and visual text quality require manual verification.

## Phase 8

Twenty-five cumulative tests passed, including 100 window lifecycles and 1,000 texture lifecycles. The stress test passed under AddressSanitizer with leak detection enabled. Valgrind could not start because the system dynamic loader lacks the required debug symbols. No system packages were installed.

The release benchmark suite ran through 100,000 objects. Measurements and methodology are in docs/performance.md and benchmarks/*.csv. A CPU-only Pygame comparison was run using an isolated environment.

## Phase 9

All 13 application examples compiled and ran with dummy drivers or headless timing. Interactive examples ran for three frames. A local Nimble install into an isolated directory succeeded, and a separate application compiled against the installed package and verified a headless surface. The first installation initialized Nimble's package registry.

## Phase 10

The final regression suite passed 30 tests across nine test programs. All nine programs also passed with AddressSanitizer and leak detection enabled. Renderer readback verified offscreen pixels. The isolated Nimble installation smoke test and all 13 application examples passed. A separate source-path test with spaces in the directory name passed.

The release candidate remains unverified on Windows, macOS and physical graphics or audio hardware.
