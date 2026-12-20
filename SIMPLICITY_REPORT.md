# Fig Phase II simplicity report

Fig Simple wraps the existing Core API. The managed loop owns initialization, the window, event polling, timing, presentation and shutdown. The SDL3 backend and explicit Core API remain available.

## Before and after

A static shape using Core:

```nim
import fig

initialize()
let w = setMode(640,480,"shape")
try:
  var input: Input
  var event: Event
  var clock = initClock(60)
  while not input.quitRequested:
    let dt = clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    w.fill(Black)
    draw.circle(w, Red, vec2(320,240), 40, true)
    w.flip()
finally:
  w.close()
  shutdown()
```

The same application using Simple:

```nim
import fig

game(640, 480, "Shape"):
  background Black
  circle(320, 240, 40, Red)
```

Simple state declared outside the game block persists across frames. The block itself runs once per frame.

## Boilerplate

Each row compares a standalone Simple program with an equivalent standalone Core and Pygame program. Counts include imports and nonblank, non-comment source lines. They measure these implementations, not the minimum possible lines for each language.

| Example | Simple | Core | Pygame | Fewer than Core | Fewer than Pygame |
| --- | ---: | ---: | ---: | ---: | ---: |
| camera | 11 | 30 | 26 | 63% | 58% |
| collision | 9 | 24 | 23 | 62% | 61% |
| fixed | 9 | 22 | 24 | 59% | 62% |
| headless | 5 | 10 | 4 | 50% | -25% |
| image | 7 | 21 | 18 | 67% | 61% |
| mouse | 4 | 17 | 16 | 76% | 75% |
| movement | 6 | 21 | 20 | 71% | 70% |
| shape | 4 | 17 | 16 | 76% | 75% |
| sound | 9 | 24 | 21 | 62% | 57% |
| text | 4 | 19 | 18 | 79% | 78% |
| thousand | 9 | 22 | 19 | 59% | 53% |
| window | 3 | 16 | 15 | 81% | 80% |

The Simple examples total 80 lines versus 243 for Core and 220 for Pygame. This is 67.1% fewer than Core and 63.6% fewer than Pygame in this set. The pure Python headless example is shorter than its Simple counterpart. See [examples](examples/simple/) and [comparison programs](phase2/comparison/). The Pygame programs use standard Pygame calls and were smoke-tested with pygame-ce 2.5.8. The available upstream Pygame 2.6.1 build lacked font and mixer modules.

## New functionality

- `game` and `gameWithFps` manage the frame loop. Contextual `dt`, `fps`, dimensions, mouse, input, window and a borrowed renderer exist only in the block.
- Target-free drawing supports shapes, clipping, batches, images, textures and cached text. Input helpers distinguish held, pressed, released and clicked states. Movement supports bindings and controller sticks.
- Seeded random helpers, angle and range conversions, vector assignment operators, and optional camera transforms support general simulations.
- `simulate` runs unpaced fixed steps. `Simulation` supports pause, resume, single steps and elapsed-time advancement.
- Managed images, sounds and fonts are cached. A licensed bundled font works without a runtime font path. Debug grids, boxes and overlays are opt-in.

## Verification

Release and AddressSanitizer each passed 53 tests across 13 programs with zero failures or skips. All 36 acceptance programs compiled or ran as appropriate, including 12 Simple, 12 Core and 12 Pygame examples. 16 complete documentation examples compiled and ran. An isolated Nimble install verified that the bundled font is packaged. Linux dummy drivers exercised the managed examples.

Mapped Nim coverage was 86.63% (1451 of 1675 covered lines). This is gcov's instrumented source-line mapping, which includes expanded templates and excludes uninstrumented lines. It is not a percentage of physical source lines.

The library grew from 1,133 to 1743 Nim lines across 16 files. Tests total 710 lines across 13 files. The 12 Simple examples contain 92 physical lines. Counts exclude generated C, vendored headers, build output and Phase II benchmark fixtures.

## Performance

See [the measured comparison](PERFORMANCE_COMPARISON.md). Median steady-state overhead stayed within 5% in the tested workloads. This is a machine-specific result. Cache lookup and text-key construction were optimized after the exploratory run.

## Design decisions and limitations

- `stopGame()` exits gracefully after the current frame. Nim already defines `quit()` as process termination, so Fig does not overload it.
- `gameWithFps` configures the limit, with zero meaning unlimited. Nested managed games and games started inside an existing Core session are rejected to protect ownership.
- Resources returned by Simple belong to the game. Close them early when appropriate. Core resources created inside a game remain the caller's responsibility.
- Text caches hold up to 256 entries and clear when full. Dynamic strings can trigger repeated rendering and allocation. Audio copies data per voice.
- Camera transforms apply to Simple drawing. Core drawing remains in its own coordinate system. There is no mandatory scene graph.
- The frame block is a template, not a separate language. Persistent state is declared outside it. A structured update/render syntax was considered and left out in favor of explicit simulation clocks.
- Physical controller input, high-DPI behavior, Windows and macOS remain unverified. SDL offscreen rendering and dummy-driver tests do not establish native display pacing.
- Native renderer access is borrowed. Direct SDL changes to clipping or logical presentation require care because Simple tracks only its own clip and camera scopes.

Reproduce the results with [Phase II instructions](phase2/README.md). Raw measurements and test logs are in [phase2/raw](phase2/raw/).
