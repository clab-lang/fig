# Fig

A little library for big ideas. Fig is a native 2D development library for Nim, built on SDL3. Make a window, draw, handle input and run simulations with a small high-level API. The original explicit API remains available for fine control.

[Installation](docs/installation.md) · [Ten runnable lessons](docs/lessons.md) · [Troubleshooting](docs/troubleshooting.md)

## Quick start

Install Nim 2, a C compiler, SDL3 and SDL3_ttf development libraries. On Linux, check them with `pkg-config --modversion sdl3 sdl3-ttf`. Linux and Windows VM testing are documented in the [Windows report](WINDOWS_COMPATIBILITY.md). See the [macOS notes](MACOS_COMPATIBILITY.md) for native verification scope.

From this repository, run `nimble install`. Save this as `hello.nim` and run `nim c -d:release -r hello.nim`.

```nim
import fig

game(800, 600, "Hello"):
  background Black
  circle(400, 300, 20, Red)
```

Close the window to exit. Fig manages the loop and its resources. To run without installing, use `nim c -d:release --path:src -r hello.nim` from this repository.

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

- [Complete beginner guide](BEGINNER_GUIDE.md) covers Simple and Core calls with examples.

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

## Optional Phase III modules

- [UI](docs/ui.md) adds immediate-mode controls, layout and graphs.
- [GPU compute](docs/gpu.md) adds explicit buffers, dispatch and readback.
- [Shaders](docs/shaders.md) adds GPU render targets, effects and custom pipelines.
- [Architecture](docs/gpu_architecture.md) and [shader toolchain](docs/shader_toolchain.md) explain backend and shader requirements.

Run the integrated showcase from the repository root with `nim c --path:src -r examples/phase3/particle_showcase.nim`. It uses SDL 3.4 or later to draw controls and particles in one window. Vulkan with SPIR-V is the tested path. Use `-d:smokeTest` and `SDL_VIDEODRIVER=offscreen` for a headless Linux smoke test.

See [Phase III results](PHASE_III_REPORT.md) and [reproduction instructions](phase3/README.md).
