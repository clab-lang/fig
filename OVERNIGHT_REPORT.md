# Fig v0.1.0 release candidate

## Status

The library and local release candidate are prepared. Automated checks passed on Linux. Physical-device and other-platform verification remain open. No repository or package was published.

## Implemented

- SDL3 initialization, headless operation, windows, renderers, CPU surfaces and owned textures
- Typed input helpers, keyboard and mouse state, text input, custom events and gamepad access
- Geometry, immediate drawing, clipping, blending and renderer readback
- PNG, JPEG and BMP output, practical image loading, pixel views and transformations
- Frame clocks, fixed steps, timers, optional sprites, masks and spatial indexing
- WAV playback, looping, channel management, music controls and Unicode text through SDL3_ttf
- Thirteen application examples, documentation, tests and benchmarks

## Verification

Linux x86_64 CachyOS, Nim 2.4.2, Nimble 0.26.2, SDL 3.4.22 and SDL3_ttf 3.2.2 were used.

- 30 tests passed across 9 programs using SDL dummy video and audio.
- All 9 programs passed with AddressSanitizer and leak detection enabled.
- 13 application examples compiled and ran with dummy drivers or headless mode.
- A clean isolated Nimble install compiled and ran a separate application against the installed files.
- Offscreen renderer readback verified expected pixels. A path containing spaces also compiled successfully.
- Valgrind could not start because required dynamic-loader debug symbols were missing. No system packages were installed.

## Benchmarks

AMD Ryzen 7 8700F, release build, SDL dummy renderer, VSync disabled. Times below are median milliseconds after warmup. Rendering includes presentation. These are software-driver results and do not establish GPU performance.

| Workload | 100 | 1,000 | 10,000 | 100,000 |
|---|---:|---:|---:|---:|
| primitive_rect | 0.038950 | 0.186701 | 1.468870 | 10.765043 |
| primitive_batch | 0.035250 | 0.129790 | 0.915810 | 5.059451 |
| sprite_render | 0.039320 | 0.200870 | 1.561241 | 12.182593 |
| texture_blit | 0.030340 | 0.134040 | 1.133200 | 7.842642 |
| pixel_write | 0.000200 | 0.001220 | 0.012020 | 0.119580 |
| collision_pairs | 0.000280 | 0.002540 | 0.024980 | 0.250270 |
| event_roundtrip | 0.097950 | 0.974440 | 9.767632 | 97.820426 |
| event_batch_256 | 0.006010 | 0.053810 | 0.538320 | 5.375381 |

Full resource lifecycle and RSS results are in [benchmarks](benchmarks/). At 100,000 sprites, the separate headless process recorded an RSS increase of about 14,964 KiB. RSS includes allocator effects.

The CPU-only rectangle comparison measured 2.659 ms for Fig and 31.162 ms for Pygame 2.6.1 at 100,000 rectangles. Both cleared and drew precomputed rectangles on 640×480 32-bit surfaces without presentation. The comparison applies to this workload and machine only. Different SDL versions and pixel layouts may affect results. See [methodology](docs/performance.md).

## Verified platforms

Linux x86_64 with SDL dummy drivers and CPU-only headless operation.

## Unverified platforms and deferred manual tests

Windows and macOS builds remain unverified. On a physical desktop, check window creation and resizing, fullscreen, high-DPI scaling, VSync, visual shape and image quality, keyboard and mouse input, IME composition and controller input. Listen for audio quality and test device changes. Verify hardware-accelerated rendering and driver behavior.

## Known limitations

- SDL3 and SDL3_ttf native development libraries are required.
- Audio loading and music playback currently use WAV. Each voice copies decoded audio into memory.
- Surface drawing writes RGBA directly. Window drawing uses renderer blending.
- Text glyph coverage depends on the font. IME behavior needs manual testing.
- Rotation of CPU images uses nearest-neighbor sampling.
- Sprite group rendering sorts layers each call. Large uniform workloads benefit from batched rectangles.
- Pixel views must remain within their withPixels block.
- Automated tests cannot establish physical display, controller or audible playback quality.

## Remaining blockers

No known blocker to local Linux headless use. Physical-device checks and Windows/macOS validation remain release-readiness work. The official Nim package registry had no exact case-insensitive fig entry when checked on 2026-12-19. Recheck before any public distribution.

## Install and run

Install Nim 2, a C compiler, SDL3 and SDL3_ttf development libraries. Ensure the compiler and linker can find their headers and libraries.

```sh
nimble install
nim c -d:release -r app.nim
```

For a checkout, run `nim c -d:release -r --path:src examples/hello.nim`. Use `bash scripts/test.sh`, `bash scripts/examples.sh` and `bash scripts/benchmark.sh` for automated checks.

## Minimal application

```nim
import fig
initialize()
let screen = setMode(800, 600, "Hello, Fig!")
try:
  var input: Input
  var event: Event
  var clock = initClock(60)
  while not input.quitRequested:
    discard clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    if input.pressed(keyEscape): break
    screen.fill(Black)
    draw.circle(screen, Green, vec2(400, 300), 30, true)
    screen.flip()
finally:
  screen.close()
  shutdown()
```

## Live verification follow-up

A subsequent live Wayland/OpenGL probe passed readback, resize, fullscreen and VSync checks. UTF-8 rendering and PulseAudio playback completed. The interactive test received keyboard and text events. No gamepads were detected. Visual and audible quality, mouse and scroll input remain unconfirmed. See [live verification](docs/live-verification.md).

The follow-up physical input diagnostic subsequently passed on Wayland. All tested keys, mouse buttons, the A+D chord and scrolling were detected with zero state mismatches. The user also confirmed visual and audible quality. See [the recorded input results](docs/live-verification.md).
