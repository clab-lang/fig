# Fig beginner guide

Fig is a native 2D library for Nim. Use it to draw windows, handle input, play audio, display text, and run simulations. This guide covers the managed **Simple** API and the explicit **Core** API exported by `import fig`. Start with Simple and use Core when you need control over individual resources or the main loop.

[Installation](docs/installation.md) · [Ten runnable lessons](docs/lessons.md) · [Troubleshooting](docs/troubleshooting.md)

## 1. Install and run

You need Nim 2, Nimble, a C compiler, SDL3 and SDL3_ttf development libraries. Linux has been verified. Windows and macOS still need platform verification.

Check your tools with

```sh
nim --version
nimble --version
pkg-config --modversion sdl3 sdl3-ttf
```

From the Fig repository, install with `nimble install`. Check the installed package with `nimble list -i`. Save the following as `hello.nim` and run `nim c -r hello.nim`. Without installing, run `nim c --path:src -r hello.nim` from the repository root. Add `-d:release` for optimized builds.

```nim
import fig

game(800, 600, "Hello Fig"):
  background Black
  circle(400, 300, 20, Red)
```

Close the window to exit. The game block runs once per frame. Fig initializes SDL, opens the window, polls events, times and presents frames, and cleans up even if an exception occurs.

## 2. Your first interactive program

```nim
import fig

var position = vec2(100, 100)
var clicks = 0

game(800, 600, "Move and click"):
  position += movement(WASD) * 200 * dt
  if clicked(Left): inc clicks
  background Black
  circle(position, 20, Green)
  circle(mouse.position, 5, Red)
  text("Clicks: " & $clicks, 20, 20)
  if pressed(keyEscape): stopGame()
```

Declare changing state outside the block so it persists. Inside the block, `dt` is elapsed seconds, `fps` is a rolling estimate, `width` and `height` are window-coordinate dimensions, and `mouse.position`, `mouse.x`, `mouse.y`, and `mouse.delta` describe the mouse. These names are scoped to the block. The borrowed `window`, `input` and native `renderer` are available there for advanced use. Do not close or destroy them.

`game(width, height, title):` targets 60 FPS. Use `gameWithFps(width, height, title, limit):` for another limit. Zero means unlimited. `stopGame()` exits after the current frame. Nim's `quit()` terminates the process immediately.

```nim
import fig

gameWithFps(640, 480, "Unlimited", 0.0):
  background Black
  text("Press Escape", 20, 20)
  if pressed(keyEscape): stopGame()
```

## 3. Drawing

The screen origin is at the top left. X increases rightward and Y downward. A `Vec2` contains floating-point `x` and `y`. A `Rect` contains integer `x`, `y`, `w`, and `h`. A `Color` contains byte `r`, `g`, `b`, and `a` fields.

```nim
import fig

game(800, 600, "Shapes"):
  background Black
  line(10, 10, 180, 60, White, thickness=2)
  line(vec2(10, 80), vec2(180, 100), Green)
  rectangle(100, 120, 80, 40, Blue)
  rectangle(rect(200, 120, 80, 40), Red, filled=false, thickness=3)
  rectangle(vec2(300, 120), vec2(80, 40), Green)
  roundedRectangle(400, 120, 100, 50, 12, White)
  roundedRectangle(rect(520, 120, 100, 50), 12, Blue, filled=false)
  circle(100, 240, 25, Red)
  circle(vec2(180, 240), 25, Green, filled=false, thickness=3)
  ellipse(280, 240, 40, 20, Blue)
  ellipse(vec2(380, 240), 40, 20, White, filled=false)
  polygon([vec2(450, 210), vec2(500, 260), vec2(420, 260)], Green)
```

| Call | Meaning |
| --- | --- |
| `background(color)` | Clear the window for this frame |
| `line(x1,y1,x2,y2,color,thickness=1)` | Draw a line, also accepts two vectors |
| `rectangle(x,y,w,h,color,filled=true,thickness=1)` | Draw a rectangle, also accepts a Rect or position and size vectors |
| `roundedRectangle(x,y,w,h,radius,color,filled=true,thickness=1)` | Draw a rounded rectangle, also accepts a Rect |
| `circle(x,y,radius,color,filled=true,thickness=1)` | Draw a circle, also accepts a center vector |
| `ellipse(x,y,rx,ry,color,filled=true,thickness=1)` | Draw an ellipse, also accepts a center vector |
| `polygon(points,color,filled=true)` | Draw a polygon from a sequence or array of vectors |
| `batchRectangles(rects,color)` | Draw filled rectangles of one color together |
| `withClip(area):` | Restrict drawing to a screen-space rectangle within the block |

`Black`, `White`, `Red`, `Green`, `Blue`, and `Transparent` are predefined. Use `rgb(80, 140, 220)` or `rgb(80, 140, 220, 128)` for a color with alpha. Alpha ranges from 0 to 255.

```nim
import fig

let tiles = [rect(10, 10, 20, 20), rect(40, 10, 20, 20)]
game(320, 240, "Clipping"):
  background Black
  withClip(rect(0, 0, 100, 100)):
    batchRectangles(tiles, Green)
    circle(100, 100, 35, Red)
```

## 4. Keyboard, mouse and controllers

`held(key)` stays true while a key is down. `pressed(key)` and `released(key)` report transitions in the current frame. Key constants represent physical scancodes. Repeated key-down events do not create new presses.

```nim
import fig

game(640, 480, "Input"):
  background Black
  if held(keySpace): circle(100, 100, 30, Green)
  if pressed(keyEnter): echo "Enter pressed"
  if released(keySpace): echo "Space released"
  if mouseHeld(Left): circle(mouse.position, 10, Blue)
  if clicked(Right): echo "Right click at ", mouse.position
  if mouseReleased(Left): echo "Left released"
  if pressed(keyEscape): stopGame()
```

Mouse buttons are `Left`, `Middle`, and `Right`. Core also exposes `mouseLeft`, `mouseMiddle`, `mouseRight`, `mouseX1`, and `mouseX2`. Simple's `clicked` means a new press, with no requirement that the button has been released.

`movement(WASD)` and `movement(Arrows)` return vectors. Opposite directions cancel and diagonal movement is normalized. Pass `normalize=false` for raw components. Define custom keys with `Bindings`.

```nim
import fig

let controls = Bindings(left: keyJ, right: keyL, up: keyI, down: keyK)
var pos = vec2(200, 200)
game(640, 480, "Custom keys"):
  pos += movement(controls) * 160 * dt
  background Black
  circle(pos, 15, Green)
```

Available keys include `keyA` through `keyZ`, `keyDigit0` through `keyDigit9`, `keyF1` through `keyF12`, `keyEnter`, `keyEscape`, `keySpace`, `keyTab`, `keyBackspace`, `keyHome`, `keyEnd`, `keyDelete`, `keyLeft`, `keyRight`, `keyUpArrow`, `keyDownArrow`, and left/right Control, Shift and Alt using names such as `keyLeftControl`.

For controllers, call `gamepads()` after initialization to obtain device IDs, then `openGamepad(id)`. Close the pad when finished. `padAxis(pad, leftX)` returns a normalized axis value, `padButton(pad, padSouth)` reads a button, and `movement(pad, deadzone=0.15)` reads the left stick. Axis names are `leftX`, `leftY`, `rightX`, `rightY`, `leftTrigger`, `rightTrigger`. Buttons include face, shoulder, stick, D-pad and system buttons. Physical controller input remains unverified.

## 5. Images

Simple loads and caches images by path for the lifetime of the game. Use a real image path relative to your current working directory. The examples below use files included in the repository.

```nim
import fig

game(640, 480, "Image"):
  let picture = image("examples/simple/assets/checker.png")
  background Black
  draw(picture, vec2(100, 100), scale=3, rotation=15,
       tint=White, opacity=200)
```

`size(picture)` returns `(w, h)`. `draw(image, position, scale=1.0, rotation=0.0, tint=White, opacity=255)` draws at the top-left position. Rotation is in degrees and scale must be positive. `close(picture)` releases it early. Calling `image` again with the same path reloads a closed image.

Core provides CPU surfaces and GPU textures for pixel manipulation or custom loading. See section 11 for `loadImage`, `newTexture`, `withPixels` and image transformations.

## 6. Audio

`sound(path)` loads and caches WAV audio. `play` returns a voice you can control. Volume ranges from 0 to 1. `loops=0` plays once, `loops=1` plays twice, and `loops=-1` repeats indefinitely.

```nim
import fig

var played = false
game(640, 480, "Sound"):
  if pressed(keySpace) and not played:
    discard play(sound("examples/simple/assets/tone.wav"), volume=0.3)
    played = true
  background Black
  text("Press Space to play", 20, 20)
```

For a retained `Voice`, use `pause(voice)`, `resume(voice)`, `stop(voice)`, `setVolume(voice, 0.5)`, `finished(voice)`, and `close(voice)`. Simple closes completed voices and closes remaining voices when the game exits. `close(soundHandle)` releases a cached sound early. Avoid playing a sound every frame unless you intend to start a new voice every frame.

Core also offers `loadSound(path)`, `tone(frequency, seconds)`, `play(sound, loops=0, volume=1.0)`, `initMixer(channels=16)`, `play(mixer, sound)`, `update(mixer)` and `close(mixer)`. A `MusicPlayer` supports `playMusic(player, sound, loops=-1, volume=1.0)`, `pause`, `resume`, `setVolume` and `stop`. Close Core sounds and voices when finished.

## 7. Text and fonts

`text(message, x, y, color=White, font=nil, size=20.0, align=left)` uses the bundled Noto Sans font unless you provide another font. Alignment can be `left`, `center`, or `right`. The X coordinate is the alignment anchor.

```nim
import fig

game(640, 480, "Text"):
  background Black
  text("Hello!", 320, 40, Green, size=32, align=center)
  let small = defaultFont(16)
  text("Bundled font", 20, 100, White, font=small)
```

Use `font("path/to/font.ttf", 24)` for your own font. Simple caches fonts by path and size and text textures by font, message and color. The text cache clears when it reaches 256 entries. Call `clearTextCache()` to release text textures early. Rapidly changing strings can cause repeated rendering. `close(fontHandle)` releases the font early.

Core supports `loadFont(path, size)`, `loadFontData(bytes, size)`, `measure(font, message)`, `renderText(font, message, color)` and `drawText(window, font, message, color, x, y, align=left)`. `renderText` returns a surface to close. `loadFontData` copies the bytes, so the input string can be released afterward.

## 8. Vectors, geometry and random numbers

```nim
import fig

let a = vec2(3, 4)
let b = vec2(8, 10)
echo length(a), " ", distance(a, b)
echo normalized(a), " ", dot(a, b)
echo a.rotated(radians(90).float32)
echo lerp(a, b, 0.5)
echo degrees(angle(a).float64)
echo direction(radians(45).float32)
echo mapRange(5, 0, 10, 0, 100)
echo clamp(12, 0, 10)

var rng = initRandom(42)
echo rng.randomPosition(640, 480)
echo rng.randomDirection()
echo rng.randomValue(1, 5)
```

Vectors support `+`, `-`, scalar `*` and `/`, plus `+=`, `-=`, `*=`, and `/=`. `normalized` returns zero for a zero vector. `angle`, `direction` and vector `rotated` use radians. `degrees` and `radians` convert units. `mapRange` maps linearly and can extrapolate. A zero-length source range is invalid. Use separate seeded `RandomSource` values for reproducible streams.

```nim
import fig

let area = rect(10, 10, 50, 40)
let other = rect(40, 20, 40, 40)
echo contains(area, vec2(20, 20))
echo overlaps(area, other)
echo intersection(area, other)
echo circlesOverlap(vec2(0, 0), 5, vec2(8, 0), 4)
```

Rectangles use half-open bounds for `contains`. Rectangles touching at an edge do not overlap. Circles touching at an edge do overlap.

## 9. Simulations and clocks

Use `simulate(hz=60, steps=1):` for a deterministic number of unpaced steps. It creates no window. `dt` is the fixed step in seconds and `tick` starts at zero. Determinism also depends on your own inputs and arithmetic.

```nim
import fig

var distanceTravelled = 0.0
simulate(hz=60, steps=600):
  distanceTravelled += 10 * dt
  if tick mod 60 == 0: echo tick
echo distanceTravelled
```

For a live simulation, keep a `Simulation` outside the game block. `advance(elapsed)` returns the number of fixed updates due. Its tick count advances immediately, so perform that many updates yourself. The default maximum is eight updates per call and excess whole steps are dropped.

```nim
import fig

var simulation = initSimulation(60)
var pos = vec2(50, 50)
game(640, 480, "Fixed updates"):
  if pressed(keySpace):
    if simulation.paused: simulation.resume()
    else: simulation.pause()
  for i in 0..<simulation.advance(dt):
    pos += vec2(60, 0) * simulation.dt
  background Black
  circle(pos, 15, Green)
```

`pause` and `resume` control advancement. `step()` advances one tick even while paused. `advance()` advances one tick when running and returns a bool. `tickCount`, `dt`, `alpha` (remaining interpolation fraction), and `dropped` (discarded seconds) expose clock state.

Core timing calls include `seconds()` for a monotonic clock, `elapsedMilliseconds(startSeconds)`, `initClock(fps=0.0)`, and `tick(clock)` for paced elapsed seconds. `clock.fps` is the estimate. `initFixedStep(hz=60, maxSteps=8)`, `advance(fixed, dt)`, and `alpha(fixed)` expose the lower-level fixed step. `FixedStep` has `step`, `accumulator`, `dropped` and `maxSteps` fields.

```nim
import fig

var timers: Timers
let id = timers.schedule(0.5, repeat=true)
echo timers.advance(1.1)
timers.cancel(id)
```

`Timers.schedule` returns an ID. `advance` returns due IDs in registration order and catches up repeating timers. Cancel timers you no longer need.

## 10. Cameras and debugging

`initCamera(position=vec2(0,0), zoom=1)` creates an optional camera. Position is the world point at the screen's top left. Zoom must be finite and positive. `withCamera(camera):` applies the transform to Simple drawing within the block. `screenSpace:` temporarily restores screen coordinates for UI.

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
    circle(worldMouse(camera), 8, Red)
  screenSpace:
    text("Arrows pan, Q/E zoom", 10, 10)
```

Use `worldToScreen(camera, point)` and `screenToWorld(camera, point)` to convert vectors. `worldMouse(camera)` converts the current mouse position. `reset(camera)` restores the identity transform. Direct Core drawing does not use Simple's camera.

```nim
import fig

game(640, 480, "Debug"):
  background Black
  debugGrid(spacing=32, color=Green)
  debugBox(rect(100, 100, 80, 40), Blue)
  debugOverlay(objects=1)
```

`debugOverlay()` shows FPS and frame time. The optional object count is supplied by you. `debugGrid` is screen-space, and `debugBox` follows the current camera.

## 11. Core lifecycle and drawing

Use Core when you need an explicit loop, multiple resources, surface operations, or direct control. Start with `initialize()`, create a window using `setMode`, close your resources, then call `shutdown()`. Use `initialize(headless=true)` for work that does not require video. A managed game owns initialization and cannot be nested inside an initialized Core session.

```nim
import fig

initialize()
try:
  let window = setMode(640, 480, "Core")
  try:
    var input: Input
    var event: Event
    var clock = initClock(60)
    while not input.quitRequested:
      let dt = clock.tick()
      input.beginFrame()
      while pollEvent(event): input.update(event)
      if pressed(input, keyEscape): break
      window.fill(Black)
      draw.circle(window, Red, vec2(100, 100), 20, filled=true)
      window.flip()
  finally:
    window.close()
finally:
  shutdown()
```

`backendVersion()` returns the SDL version tuple. `setMode(w,h,title,resizable=true,hidden=false,fullscreen=false)` returns a `Window`. Window calls include `id`, `size`, `pixelSize`, `setTitle`, `resize`, `setFullscreen`, `setVisible`, `setVsync`, `setLogicalSize`, `fill`, `flip`, `setClip`, `clearClip`, `capture`, `rendererName`, and `close`. `videoDriver()` reports the active video driver. `capture(window)` returns a surface and is best called before `flip`; readback can be expensive. Logical size `(0,0)` disables logical sizing.

Core drawing takes a target and color first. The target can be a window or CPU surface. Core shapes default to outlines except polygons. Examples of calls follow.

```nim
import fig

game(320, 240, "Core drawing"):
  draw.line(window, White, vec2(0, 0), vec2(100, 100), thickness=2)
  draw.polyline(window, Green, [vec2(0, 20), vec2(40, 40), vec2(80, 20)])
  draw.rectangle(window, Blue, rect(10, 10, 80, 40), filled=true)
  draw.roundedRectangle(window, White, rect(20, 60, 80, 40), 8)
  draw.circle(window, Red, vec2(100, 100), 20)
  draw.ellipse(window, Green, vec2(160, 100), 30, 15)
  draw.polygon(window, Red, [vec2(10, 10), vec2(30, 40), vec2(0, 40)])
  rectangles(window, White, [rect(0, 0, 10, 10)])
```

The example uses the borrowed `window` inside a game. `draw.polyline` accepts `closed=true`. `rectangles` batches filled rectangles on a window.

### Surfaces, pixels and textures

```nim
import fig

initialize(headless=true)
try:
  let surface = newSurface(32, 32)
  try:
    surface.fill(Black)
    withPixels(surface, pixels):
      pixels[2, 3] = Red
      echo pixels[2, 3].r
    saveImage(surface, "pixel.png", png)
  finally:
    surface.close()
finally:
  shutdown()
```

This example writes `pixel.png` in the current directory. `newSurface(w,h)` and `loadImage(path)` return a `Surface`. Use `size`, `fill(color)` or `fill(color, rect)`, `pixel(x,y)`, `setPixel(x,y,color)`, `setClip`, `clearClip`, `setAlpha`, and `setColor`. `withPixels(surface, view):` locks pixels for indexed reads and writes. Do not retain or copy the view or close the surface inside the block.

`crop(surface, rect)`, `scaled(surface, w, h, smooth=false)`, `flipped(surface, horizontal=false, vertical=false)`, and `rotated(surface, degrees)` return new surfaces. `saveImage(surface, path, format=png, quality=90)` supports `png`, `jpeg`, and `bmp`. `blit(src, dst, x, y)` copies a surface, with an overload `blit(src, dst, area, x, y)`.

`newTexture(window, surface)` creates a texture owned by that window. `size(texture)`, `setColor(texture, color)`, `setAlpha(texture, alpha)`, and `blit(texture, x, y, w, h, angle=0.0, flip=0)` are available. Simple can also `draw(texture, position, scale=..., rotation=..., tint=..., opacity=...)` inside a game. Close textures before closing their window.

### Events and text entry

In a Core loop, call `input.beginFrame()` once, then `input.update(event)` for each event returned by `pollEvent(event)`. `waitEvent(event, timeoutMs=-1)` waits for an event, with a negative timeout waiting indefinitely. `held(input,key)`, `pressed(input,key)`, `released(input,key)`, `mouseHeld(input,buttonNumber)`, `mousePressed` and `mouseReleased` read state. `input.mouse` holds the last position and `input.quitRequested` signals a close request.

An `Event` contains `kind`, `window`, `device`, `timestamp`, `code`, `value`, `repeated`, `position`, `motion`, and `text`. Use `key(event)` for key events, `axis(event)` for gamepad-axis events, and `button(event)` for gamepad button events. Event kinds include `quit`, `windowClose`, `windowResize`, `focusGained`, `focusLost`, `keyDown`, `keyUp`, `mouseMove`, `mouseDown`, `mouseUp`, `mouseWheel`, `textInput`, and gamepad events.

For typed text, call `startTextInput(window)`, collect `event.text` when `event.kind == textInput`, and call `stopTextInput(window)` afterward. For application events, use `let kind = newEventType()` and `post(kind, code, window=0'u32)`; receive the result through the event loop.

`gamepads()` lists device IDs. `openGamepad(id)` returns a pad to `close`. The axis and button enums are `GamepadAxis` and `GamepadButton`. Button constants include `padSouth`, `padEast`, `padWest`, `padNorth`, `padBack`, `padGuide`, `padStart`, `padLeftStick`, `padRightStick`, `padLeftShoulder`, `padRightShoulder` and `padDpadUp/Down/Left/Right` (each direction is a separate name).

### Optional sprites and collision

Sprites are optional helpers. You can also keep plain vectors and draw them yourself.

```nim
import fig

var group: Group
let sprite = newSprite(vec2(10, 10), vec2(20, 20), Green)
sprite.velocity = vec2(30, 0)
group.add(sprite)
group.update(0.5'f32)
var index = initSpatialIndex(64)
index.rebuild(group)
echo index.query(rect(0, 0, 100, 100)).len
```

`newSprite(position, size, color=White, layer=0, texture=nil)` returns a `Sprite` with `position`, `velocity`, `size`, `color`, `texture`, `layer`, and `alive` fields. `bounds(sprite)` returns an integer rectangle. `update(sprite, dt)` moves a live sprite. `collides(a,b)` tests rectangles and `circleCollides(a,b)` uses inscribed circles.

A `Group` supports `add`, `remove`, `len`, `update(group, dt)`, `render(group, window)`, and iteration with `for s in sprites(group)`. Updating a group removes dead sprites. Rendering uses layers. Textures remain owned by their window and caller.

`initSpatialIndex(cellSize=64)` creates a broad-phase index. Call `rebuild(index, group)` after moving sprites, then `query(index, area)` for candidates overlapping an area. `newMask(w,h)` creates a bit mask with `mask[x,y]` reads and writes. `maskFromSurface(surface, threshold=127)` uses alpha values above the threshold. `maskOverlap(a,b,offsetX,offsetY)` tests B's position relative to A.

## 12. Resource ownership and troubleshooting

- Simple's images, fonts and sounds belong to the game. Do not use them after the game exits. Explicit `close` is available for early release. Re-request a closed asset to reload it.
- Core resources remain your responsibility. Close textures before windows and close surfaces, fonts, sounds, voices and gamepads before shutdown. Use `try/finally` for cleanup.
- Fig generally raises `FigError` for backend failures. Invalid mathematical arguments can raise `ValueError`. Check asset paths relative to the program's working directory.
- A blank window usually means you forgot to draw each frame in Simple or call `flip` in Core. Clear the background before drawing.
- If movement is too fast, multiply speed by `dt`. Use fixed simulation steps when update timing must be independent of rendering.
- If text is slow, reuse stable strings and fonts. Batch uniform rectangles and load assets once or use Simple's cache. Audio data is copied per voice.
- For automated graphical tests on Linux, `SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy` can run supported tests without a visible window. Some rendering features require a real renderer.

## 13. Where to go next

The repository includes runnable programs in `examples/simple/`. Run one with `nim c --path:src -r examples/simple/simple_movement.nim` from the repository root. The compact [cheatsheet](CHEATSHEET.md) is useful for lookups. [Core reference](docs/api.md) and its linked topic guides provide additional details. [Performance comparison](PERFORMANCE_COMPARISON.md) records measured workloads and limitations.

## 14. Quick API index

All names below are available through `import fig`. Calls written with a receiver first, such as `window.size()`, can also be written as `size(window)`. Simple calls that need a game context must appear inside `game` or `gameWithFps`.

### Simple

| Area | Calls and values |
| --- | --- |
| Loop | `game(w,h,title):`, `gameWithFps(w,h,title,limit):`, `stopGame()`, `dt`, `fps`, `width`, `height`, `window`, `input`, `renderer` |
| Mouse | `mouse.position`, `mouse.delta`, `mouse.x`, `mouse.y`, `clicked(button)`, `mouseHeld(button)`, `mouseReleased(button)` |
| Keys | `held(key)`, `pressed(key)`, `released(key)`, `movement(bindings, normalize=true)`, `movement(pad, deadzone=0.15, normalize=true)`, `Bindings`, `WASD`, `Arrows` |
| Shapes | `background`, `line`, `rectangle`, `roundedRectangle`, `circle`, `ellipse`, `polygon`, `batchRectangles`, `withClip` |
| Assets | `image(path)`, `size(image)`, `draw(image,position,...)`, `draw(texture,position,...)`, `sound(path)`, `play(sound,volume=1.0,loops=0)`, `font(path,size=20.0)`, `defaultFont(size=20.0)`, `close` |
| Text | `text(message,x,y,color=White,font=nil,size=20.0,align=left)`, `clearTextCache()` |
| Camera | `initCamera(position=vec2(0,0),zoom=1)`, `worldToScreen`, `screenToWorld`, `worldMouse`, `reset`, `withCamera`, `screenSpace` |
| Debug | `debugOverlay(objects=-1)`, `debugGrid(spacing=32,color=Green)`, `debugBox(area,color=Green)`, `debugBox(window,area,color=Green)`, `elapsedMilliseconds(startSeconds)` |

### Values and simulations

- Construct values with `vec2(x,y)`, `point(x,y)`, `rect(x,y,w,h)`, and `rgb(r,g,b,a=255)`.
- Vector calls are `dot(a,b)`, `length(v)`, `distance(a,b)`, `normalized(v)`, `rotated(v,radians)`, `lerp(a,b,t)`, `angle(v)`, and `direction(radians)`.
- Geometry calls are `contains(rect,point)`, `overlaps(a,b)`, `intersection(a,b)`, and `circlesOverlap(centerA,radiusA,centerB,radiusB)`.
- Conversion and random calls are `radians(degrees)`, `degrees(radians)`, `mapRange(value,sourceMin,sourceMax,targetMin,targetMax)`, `initRandom(seed)`, `randomValue(rng,low=0,high=1)`, `randomPosition(rng,w,h)`, and `randomDirection(rng)`.
- Time calls are `seconds()`, `initClock(fps=0)`, `tick(clock)`, `initFixedStep(hz=60,maxSteps=8)`, `advance(fixed,dt)`, `alpha(fixed)`, `schedule(timers,delay,repeat=false)`, `cancel(timers,id)`, and `advance(timers,dt)`.
- Simulation calls are `simulate(hz=60,steps=1):`, `initSimulation(hz=60,maxSteps=8)`, `dt`, `tickCount`, `alpha`, `dropped`, `pause`, `resume`, `step`, and `advance`. The no-elapsed `advance(simulation)` performs one running tick; `advance(simulation,elapsed)` returns a count.

### Core

| Area | Calls |
| --- | --- |
| Lifetime | `initialize(headless=false)`, `shutdown()`, `backendVersion()` |
| Window | `setMode(w,h,title,resizable=true,hidden=false,fullscreen=false)`, `id`, `size`, `pixelSize`, `setTitle`, `resize`, `setFullscreen`, `setVisible`, `setVsync`, `setLogicalSize`, `fill`, `flip`, `setClip`, `clearClip`, `capture`, `rendererName`, `videoDriver()`, `close` |
| Drawing | `draw.line(target,color,a,b,thickness=1)`, `draw.polyline(target,color,points,thickness=1,closed=false)`, `draw.rectangle(target,color,rect,filled=false,thickness=1)`, `draw.roundedRectangle(target,color,rect,radius,filled=false,thickness=1)`, `draw.circle(target,color,center,radius,filled=false,thickness=1)`, `draw.ellipse(target,color,center,rx,ry,filled=false,thickness=1)`, `draw.polygon(target,color,points,filled=true)`, `rectangles(window,color,items)` |
| Surfaces | `newSurface(w,h)`, `loadImage(path)`, `saveImage(surface,path,format=png,quality=90)`, `size`, `fill`, `pixel`, `setPixel`, `withPixels`, `setClip`, `clearClip`, `setAlpha`, `setColor`, `blit`, `crop`, `scaled`, `flipped`, `rotated`, `close` |
| Textures | `newTexture(window,surface)`, `size`, `belongsTo`, `setAlpha`, `setColor`, `blit(texture,x,y,w,h,angle=0,flip=0)`, `close` |
| Events | `pollEvent`, `waitEvent`, `beginFrame`, `update(input,event)`, `held`, `pressed`, `released`, `mouseHeld`, `mousePressed`, `mouseReleased`, `key(event)`, `axis(event)`, `button(event)`, `newEventType()`, `post`, `startTextInput`, `stopTextInput` |
| Controllers | `gamepads()`, `openGamepad(id)`, `padAxis`, `padButton`, `close` |
| Sound | `loadSound(path)`, `tone(frequency,seconds)`, `play`, `pause`, `resume`, `stop`, `finished`, `setVolume`, `close`, `initMixer(channels=16)`, `update(mixer)`, `playMusic` |
| Fonts | `loadFont(path,size)`, `loadFontData(data,size)`, `measure`, `renderText`, `drawText`, `close` |
| Sprites | `newSprite`, `bounds`, `update`, `collides`, `circleCollides`, `add`, `remove`, `len`, `sprites`, `render`, `initSpatialIndex`, `rebuild`, `query`, `newMask`, `maskFromSurface`, `maskOverlap` |

Controller button names also include `padMisc1` through `padMisc6`, `padRightPaddle1`, `padLeftPaddle1`, `padRightPaddle2`, `padLeftPaddle2`, and `padTouchpad`. `padDpadUp`, `padDpadDown`, `padDpadLeft`, and `padDpadRight` are separate constants.

Event kinds are `unknown`, `quit`, `windowClose`, `windowResize`, `focusGained`, `focusLost`, `keyDown`, `keyUp`, `mouseMove`, `mouseDown`, `mouseUp`, `mouseWheel`, `textInput`, `gamepadAdded`, `gamepadRemoved`, `gamepadAxis`, `gamepadDown`, `gamepadUp`, and `custom`. Use a Core loop if you need to inspect events directly, since Simple consumes them before your frame block.

## 15. Optional UI, GPU compute and shaders

Import these modules only when needed. Ordinary Fig programs do not initialize a GPU device or UI context.

### UI

For one slider, call `slider("Speed", speed, 0, 10)` directly in the game loop. Fig starts the frame for you. See [lesson 7](docs/lessons.md#7-build-a-control). Create an explicit context as shown below when you want to change the theme or check input capture.

~~~nim
import fig
import fig/ui

var controls = initUi()
var speed = 1.0
game(640,480,"Controls"):
  background Black
  uiFrame(controls,window,input):
    panel("Settings",rect(10,10,250,180)):
      discard slider("Speed",speed,0,10)
      if button("Reset"): speed = 1
~~~

The UI includes buttons, checkboxes, radio buttons, sliders, numeric and text inputs, dropdowns, color pickers, graphs and layouts. Use `mouseCaptured()` and `keyboardCaptured()` on the context to avoid conflicting application input. See [UI guide](docs/ui.md) for focus, styling and cleanup.

### GPU compute

GPU programs require a supported device and compiled shader. SDL initializes video even when no window is created. Close every child resource before closing its device.

~~~nim
import fig/gpu

proc main() =
  let device = initGpu()
  defer: device.close()
  let a = device.buffer([1'f32,2,3])
  defer: a.close()
  let b = device.buffer([4'f32,5,6])
  defer: b.close()
  let c = buffer[float32](device,3)
  defer: c.close()
  let add = device.loadComputeShader("phase3/shaders/add.comp.spv",2,1)
  defer: add.close()
  add.dispatch([a,b],[c],[groupsFor(3,64),1,1])
  echo c.read()
main()
~~~

Dispatch submits work. Reading waits for completion. Use batches and fences to control synchronization, or readback tickets for asynchronous downloads. Run from the repository root. See [GPU guide](docs/gpu.md) for layouts, transfers and errors.

### Shaders

The [shader guide](docs/shaders.md) covers offscreen targets, built-in effects, custom SPIR-V pipelines, cameras and GPU windows. The [showcase](examples/phase3/particle_showcase.nim) uses one GPU-backed window for both controls and particles. Compute results feed the GPU rendering pass directly. See [toolchain](docs/shader_toolchain.md) for rebuilding shaders and [architecture](docs/gpu_architecture.md) for limitations.
