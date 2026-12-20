# Learn Fig in ten small programs

[Install Fig](installation.md), save one block at a time as `lesson.nim` in the checkout and run `nim c --path:src -r lesson.nim`. Close each window before starting the next. The last two lessons use the GPU.

## 1. Open a window

The game repeats its indented block until you close the window. Clear the previous frame each time.

~~~nim
import fig

game(480, 320, "First window"):
  background Black
~~~

## 2. Draw shapes

Coordinates start at the top left. A circle takes its center and radius. A rectangle starts at its corner.

~~~nim
import fig

game(480, 320, "Shapes"):
  background Black
  rectangle(40, 60, 90, 40, Blue)
  circle(240, 160, 30, Red)
~~~

## 3. Handle input

The dot follows the mouse. Hold the space bar to change its color.

~~~nim
import fig

game(480, 320, "Input"):
  background Black
  circle(mouse.position, 12, if held(keySpace): Green else: White)
~~~

## 4. Move an object

Keep the position outside the loop. Multiply pixels per second by the time since the last frame to get distance.

~~~nim
import fig

var pos = vec2(200, 150)
game(480, 320, "Move with arrows"):
  background Black
  pos += movement(Arrows) * 150 * dt
  circle(pos, 15, Green)
~~~

## 5. Draw a texture

Fig uploads the image once and keeps it for later frames. Run from the checkout so it can find the sample file.

~~~nim
import fig

game(480, 320, "Texture"):
  background Black
  draw(image("examples/simple/assets/checker.png"), mouse.position, scale=3)
~~~

## 6. Detect a collision

Move the small box into the blue box. Sharing an edge alone does not count as overlap.

~~~nim
import fig

let wall = rect(180, 90, 80, 100)
game(480, 320, "Collision"):
  background Black
  let player = rect(mouse.x.int, mouse.y.int, 20, 20)
  rectangle(wall, Blue)
  rectangle(player, if overlaps(player, wall): Red else: Green)
~~~

## 7. Build a control

Drag the slider. It writes directly to the variable, so the circle changes in the same frame.

~~~nim
import fig
import fig/ui

var speed = 1.0
game(800, 600, "Demo"):
  background Black
  slider("Speed", speed, 0, 10)
  circle(mouse.position, speed * 10, Red)
~~~

## 8. Run a simulation

This program runs one second of simulated motion in 60 steps. It prints about 120 even if the computer finishes sooner.

~~~nim
import fig

var distance = 0.0
simulate(hz=60, steps=60):
  distance += 120 * dt
echo distance
~~~

## 9. Compute on the GPU

Each thread adds one pair of numbers. One group of 64 threads covers three elements. The shader skips the extra threads. Reading waits for completion and copies the result back. Each scope releases its resource on exit.

~~~nim
import fig/gpu

withGpu(device):
  withGpuResource(a, device.buffer([1'f32, 2, 3])):
    withGpuResource(b, device.buffer([4'f32, 5, 6])):
      withGpuResource(c, buffer[float32](device, 3)):
        withGpuResource(add, device.loadComputeShader("phase3/shaders/add.comp.spv", 2, 1)):
          add.dispatch([a,b], [c], [groupsFor(3,64),1,1])
          doAssert c.read() == @[5'f32, 7, 9]
~~~

## 10. Use a shader

A fragment shader chooses a color for each pixel. Load the gradient once. Submit the drawing commands before using the image in the same window. The renderer reads the device texture directly. The cleanup callback runs before the renderer closes.

~~~nim
import fig
import fig/[gpu, shaders]

var scene: RenderTarget
var gradient: GraphicsPipeline
gpuGame(640, 360, "Gradient"):
  if scene == nil:
    scene = gpuDevice.renderTarget(640, 360)
    onGameClose(proc() = scene.close())
    gradient = gpuDevice.loadGraphicsPipeline("phase3/shaders/fullscreen.vert.spv",
      "phase3/shaders/gradient.frag.spv")
    onGameClose(proc() = gradient.close())
    withGpuResource(batch, gpuDevice.beginBatch()):
      batch.renderPass(gradient, scene, [], nil, [], 3)
      batch.submit().close()
  window.drawTarget(scene, 0, 0, width.float, height.float)
  text("GPU gradient", 12, 12, White)
~~~

Try changing the blue channel in `phase3/shaders/gradient.frag` and [rebuild the shaders](shader_toolchain.md). See [effects](shaders.md) for a second pass that filters the result.
