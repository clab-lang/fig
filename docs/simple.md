# Fig Simple guide

Import `fig` for both the Simple and Core APIs. Simple wraps the same SDL3-backed resources as Core. Use Core directly when you need explicit control over windows, lifetimes or the application loop.

## Quick start and scope

```nim
import fig

game(800, 600, "Hello"):
  background Black
  circle(400, 300, 20, Red)
```

The block runs once per frame. Fig initializes SDL, creates a window and renderer, polls input, limits to 60 FPS, presents the frame and closes managed resources on exit, including exceptions. Use `gameWithFps(800, 600, "Fast", 0.0):` for unlimited rendering or pass another FPS limit. `gameWithFps` is also available. The close button exits automatically. Use `stopGame()` for a graceful exit after the current frame. Nim's `quit()` terminates the process, so it is intentionally not overloaded.

Inside the block, `dt` is the previous frame's elapsed seconds, `fps` is an estimate updated about twice a second, and `width` and `height` are window-coordinate dimensions. `mouse.position`, `mouse.x`, `mouse.y` and `mouse.delta` use window coordinates. `window` and `input` borrow the Core objects. `renderer` is a borrowed native SDL renderer pointer. Never destroy or close these borrowed handles. Context values exist only in the block.

The block runs every frame. Declare persistent application state outside it:

```nim
import fig

var position = vec2(100, 100)
game(640, 480, "Move"):
  position += movement(WASD) * 200 * dt
  background Black
  circle(position, 20, Green)
  if pressed(keyEscape): stopGame()
```

A nested managed game or a game started while Core is initialized raises `FigError`. Use Core's `initialize` and `shutdown` for an independently owned session.

## Drawing

Coordinates increase rightward and downward. Shapes are filled by default. Pass `filled=false` for an outline and `thickness=2` for a thicker outline.

```nim
import fig

game(640, 480, "Shapes"):
  background Black
  line(10, 10, 100, 60, White)
  rectangle(100, 100, 80, 40, Blue)
  circle(vec2(250, 120), 30, Red, filled=false, thickness=3)
  ellipse(360, 120, 40, 20, Green)
  roundedRectangle(rect(420, 80, 100, 60), 12, White)
  polygon([vec2(30,200), vec2(70,260), vec2(10,260)], Green)
```

`line` also accepts two vectors. `rectangle` accepts a `Rect` or position and size vectors. `ellipse` accepts a center vector. `batchRectangles(rects, color)` submits filled rectangles together. Use `rgb(r,g,b,a)` for colors with alpha from 0 to 255. `withClip(rect):` clips in screen coordinates and restores the previous Simple clip on exit.

## Input

`held(keyA)` is true while a key is down. `pressed` and `released` describe transitions in the current frame. `clicked(Left)` tests a new mouse press, while `mouseHeld(Left)` and `mouseReleased(Left)` test the other states. `Middle` and `Right` are also available. Physical scancodes are used. For text entry use Core's `window.startTextInput()`, read `textInput` events through your own Core loop, and stop text input afterward.

`movement(WASD)` and `movement(Arrows)` return normalized vectors. Disable normalization with `movement(WASD, normalize=false)`. Custom keys use `Bindings(left: keyA, right: keyD, up: keyW, down: keyS)`. An opened Core gamepad can be read with `movement(pad, deadzone=0.15)`; close it before the game ends. Controller hardware remains unverified.

## Mathematics

`vec2(x,y)` uses float32 values. Vectors support arithmetic, `length`, `distance`, `dot`, `normalized`, `angle`, `rotated` and `lerp`. Angles for vector operations are radians. `direction(angle)` returns a unit vector. `degrees` and `radians` convert units. Use Nim's `clamp` for bounds and `mapRange` for linear mapping. Mapping can extrapolate.

```nim
import fig

var rng = initRandom(42)
let position = rng.randomPosition(640, 480)
let velocity = rng.randomDirection() * 100
echo position, " ", velocity, " ", rng.randomValue(1, 5)
```

Keep a separate `RandomSource` for reproducible streams. Use `rect`, `contains`, `overlaps`, `intersection` and `circlesOverlap` for geometry. Rebuild a `SpatialIndex` after moving sprites when using Core's broad phase.

## Images

```nim
import fig

game(640, 480, "Image"):
  let player = image("examples/simple/assets/checker.png")
  background Black
  draw(player, vec2(100, 100), scale=3, rotation=15, tint=White, opacity=200)
```

Run this example from the repository root. The image is loaded once per path per game; subsequent calls retrieve the cached texture. Rotation is in degrees. `image.size()` returns pixel dimensions. `draw` also accepts an open Core texture belonging to the game window. It sets that texture's color and alpha modulation. Close a managed image early with `close`; requesting its path again reloads it. Core's `loadImage`, surfaces and textures remain available for transformations and pixel access.

## Audio and text

```nim
import fig

var played = false
game(640, 480, "Sound"):
  if not played:
    play(sound("examples/simple/assets/tone.wav"), volume=0.3)
    played = true
  background Black
  text("Playing a tone", 20, 20)
```

WAV sounds are cached by path. `play` returns a voice for pause, resume, stop and volume controls. The game closes finished voices and all remaining voices on exit. `loops=-1` repeats indefinitely. Audio data is copied per voice.

`text("Score", 20, 20, White)` uses a bundled Noto Sans font at size 20. Choose `size=32`, `align=center` or `align=right`, or use `font=font("path.ttf", 24)`. Font files and sizes are cached. Rendered text textures are cached by font, text and color. The cache clears at 256 entries; call `clearTextCache()` to release it sooner. Frequently changing text can cause repeated rendering and allocation. Font coverage depends on the selected font.

## Simulations

```nim
import fig

var distance = 0.0
simulate(hz=60, steps=10000):
  distance += 10 * dt
echo distance
```

`simulate` runs exactly the requested number of steps without sleeping or creating a window. `tick` starts at zero. For a live application, use `initSimulation(60)` and run `for step in 0..<simulation.advance(dt):` with `simulation.dt` as the fixed step. `pause` and `resume` control advancement. `step()` advances once even while paused. `alpha` is the interpolation fraction and `dropped` is discarded time in seconds. The default maximum is eight steps per advance.

A paused simulation can still advance one tick explicitly.

```nim
import fig

var simulation = initSimulation(60)
simulation.pause()
simulation.step()
echo simulation.tickCount
```

## Cameras and debugging

```nim
import fig

var camera = initCamera()
game(640, 480, "Camera"):
  camera.position += movement(Arrows) * 150 * dt
  if held(keyQ): camera.zoom = max(0.25'f32, camera.zoom - dt.float32)
  if held(keyE): camera.zoom = min(4'f32, camera.zoom + dt.float32)
  background Black
  withCamera(camera):
    rectangle(100, 100, 80, 40, Blue)
  screenSpace:
    text("Arrows pan, Q/E zoom", 10, 10)
```

Camera position is the world coordinate at the screen's top-left. `worldToScreen` and `screenToWorld` convert vectors. `worldMouse(camera)` converts the current mouse position. `camera.reset()` restores identity. Zoom must be finite and positive. `screenSpace` temporarily uses the identity camera for UI. Camera scopes restore the previous transform even on exceptions.

Opt into `debugOverlay(objects=1000)`, `debugBox(rect)` and `debugGrid(spacing=32)` as needed.

```nim
import fig

game(640, 480, "Debug"):
  background Black
  debugGrid(spacing=32)
  debugBox(rect(100, 100, 80, 40), Blue)
  debugOverlay(objects=1)
```
 `seconds()` and `elapsedMilliseconds(start)` measure elapsed work. Debug text uses the same cache as normal text.

## Ownership and advanced use

Managed images, fonts, sounds and voices belong to the game block. Do not use them after it exits. Early `close` is supported for images, fonts and sounds. Resources created with Core APIs remain your responsibility. Close Core textures before their window, then close other resources before shutdown. Avoid closing the borrowed `window` or destroying `renderer`.

The original `initialize`, `setMode`, `pollEvent`, `initClock`, `draw` primitives and resource APIs remain available. See [Core API](api.md) for explicit usage and ownership. Simple drawing respects `withCamera`; direct Core drawing uses its own coordinates. If you change logical presentation or clipping through Core, account for those transforms yourself.

## Performance

Batch uniform rectangles, load assets once or reuse cached handles, and prefer stable text strings where possible. Simple caching retains resources until game exit unless explicitly closed. A closed cache entry is replaced on the next request. Cache keys use the supplied path, so use consistent paths. Core can provide tighter control over resource lifetimes and allocation.

See [the performance comparison](../PERFORMANCE_COMPARISON.md) for measured overhead and [examples](../examples/simple/) for standalone programs.
