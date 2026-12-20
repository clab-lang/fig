# Fig

A little library for big ideas. Fig is a native 2D development library for Nim, built on SDL3. Make a window, draw, handle input and run simulations with a small high-level API. The original explicit API remains available for fine control.

## Quick start

Install Nim 2, a C compiler, SDL3 and SDL3_ttf development libraries. On Linux, check them with `pkg-config --modversion sdl3 sdl3-ttf`. Linux is verified. Windows and macOS still need platform verification.

From this repository, run `nimble install`. Save this as `hello.nim` and run `nim c -d:release -r hello.nim`.

```nim
import fig

game(800, 600, "Hello"):
  background Black
  circle(400, 300, 20, Red)
```

Close the window or press the window close button to exit. Fig manages the loop and its resources. To run without installing, use `nim c -d:release --path:src -r hello.nim` from this repository.

## Move something

State declared outside the game block persists between frames. Time is in seconds.

```nim
import fig

var position = vec2(100, 100)
game(800, 600, "Move with WASD"):
  position += movement(WASD) * 200 * dt
  background Black
  circle(position, 20, Green)
  if pressed(keyEscape): stopGame()
```

## Explore

- [Simple API guide](docs/simple.md) covers drawing, input, math, assets, simulations, cameras and ownership.
- [Cheatsheet](CHEATSHEET.md) lists common operations.
- [Twelve runnable examples](examples/simple/) cover windows through headless simulation.
- [Core API](docs/api.md) and [display](docs/display.md), [events](docs/events.md), [images](docs/images.md), [timing](docs/timing.md), [sprites](docs/sprites.md) and [media](docs/media.md) document the explicit API.
- [Simplicity report](SIMPLICITY_REPORT.md) and [performance comparison](PERFORMANCE_COMPARISON.md) contain measured results and limitations.
- [Original engineering audit](audit/FINAL_REPORT.md) records the earlier core validation.

## Tests

```sh
bash scripts/test.sh
```

The test script uses SDL dummy drivers by default. See [Phase II reproduction](phase2/README.md) for benchmarks, example checks and sanitizer runs. Fig is MIT licensed. See [third-party licenses](THIRD_PARTY.md) for SDL, image codecs and the bundled Noto Sans font.
