# Fig

A little library for big ideas. Fig is a native 2D library for Nim with SDL3 windows, drawing, input, images, timing, optional sprites, audio and text.

## Requirements

Use Nim 2, a C compiler, SDL3 development headers and libraries, and SDL3_ttf development headers and libraries. Fig links to SDL3 and SDL3_ttf. Linux is the verified development platform. Windows and macOS builds require matching native libraries and compiler search paths and remain unverified.

Install the SDL development packages using your platform's normal package manager or official releases. Make sure the compiler can find SDL3/SDL.h and SDL3_ttf/SDL_ttf.h and the linker can find SDL3 and SDL3_ttf. On Linux, pkg-config --modversion sdl3 sdl3-ttf can confirm their presence.

## Install locally

From the repository root, run

```sh
nimble install
```

Then compile an application with `nim c -d:release -r app.nim`. For development without installation, use `nim c --path:src -r examples/hello.nim`.

## Five-minute quickstart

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

Fig leaves the application loop in your hands. Close owned resources before shutdown. Textures must close before their window. See [ownership and display](docs/display.md).

## Learn

- [Beginner tutorials](docs/tutorials.md)
- [Public API guide](docs/api.md)
- [Events](docs/events.md), [drawing](docs/geometry.md), [images](docs/images.md)
- [Timing](docs/timing.md), [sprites](docs/sprites.md), [audio and fonts](docs/media.md)
- [Performance](docs/performance.md) and [Pygame migration](docs/migration.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Verification](docs/verification.md) and [release report](OVERNIGHT_REPORT.md)

## Examples and tests

Examples live in examples/. Interactive examples accept `--frames:N` for a finite smoke run. The moving-object example also accepts `--objects:N`.

```sh
nim c -d:release -r --path:src examples/keyboard.nim
bash scripts/test.sh
bash scripts/benchmark.sh
```

The test script uses SDL dummy video and audio by default. Set SDL_VIDEODRIVER or SDL_AUDIODRIVER to override them. Dummy execution cannot verify physical display or audio quality.

Original Fig code is MIT licensed. See [third-party licenses](THIRD_PARTY.md).
