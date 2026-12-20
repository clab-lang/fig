# Fig Simple cheatsheet

```nim
import fig
game(800, 600, "Hello"):
  background Black
  circle(400, 300, 20, Red)
```

| Task | Example |
| --- | --- |
| Stop | `if pressed(keyEscape): stopGame()` |
| Move | `position += movement(WASD) * 200 * dt` |
| Mouse | `circle(mouse.position, 12, Green)` |
| Click | `if clicked(Left): echo mouse.position` |
| Rectangle | `rectangle(10, 20, 80, 40, Blue)` |
| Outline | `circle(50, 50, 20, Red, filled=false)` |
| Line | `line(0, 0, 100, 100, White)` |
| Image | `draw(image("player.png"), position, scale=2)` |
| Sound | `play(sound("hit.wav"), volume=0.5)` |
| Text | `text("Score: 100", 20, 20, White)` |
| Camera | `withCamera(camera):` then draw inside |
| UI | `screenSpace:` then draw inside |
| Debug | `debugOverlay(objects=1000)` |
| Batch | `batchRectangles(rects, Green)` |
| Time | `dt` in seconds, `fps` estimate |
| Math | `distance(a,b)`, `normalized(v)`, `mapRange(...)` |

```nim
import fig
simulate(hz=60, steps=10000):
  if tick mod 60 == 0: echo dt
```

Resources from `image`, `sound`, `font` and `defaultFont` live until game exit. Close early if needed. Keep persistent state outside the game block. See [the full guide](docs/simple.md).

## Optional Phase III

| Task | Call |
| --- | --- |
| UI context | `var controls = initUi()` after importing `fig/ui` |
| UI frame | `uiFrame(controls,window,input):` |
| Controls | `button("Reset")`, `slider("Speed",speed,0,10)`, `checkbox("Pause",paused)` |
| Graph | `plot("Population",history)` |
| GPU device | `let device = initGpu()` after importing `fig/gpu` |
| Buffer | `device.buffer([1'f32,2,3])` |
| Dispatch | `kernel.dispatch([inputBuffer],[outputBuffer],[1,1,1])` |
| Download | `outputBuffer.read()` |
| Effect | `batch.effect(effects,source,target,vignette,0.8'f32)` after importing `fig/shaders` |

Close GPU children before their device. See [GPU](docs/gpu.md), [UI](docs/ui.md) and [shaders](docs/shaders.md).

## Short forms

- Import `fig/ui` and use `slider("Speed", speed, 0, 10)` directly inside `game`.
- Use `withGpuResource(values, device.buffer(data)):` for cleanup at block exit.
- Import `fig` and `fig/[gpu, shaders]` for `gpuGame(800, 600, "Demo"):`. Submit the pass before `window.drawTarget(scene, 0, 0, width.float, height.float)`.

[Try the ten lessons](docs/lessons.md).
