# GPU architecture guide

See [the architecture investigation](../GPU_ARCHITECTURE.md) for the backend probe and design decisions.

A GPU device owns buffers, pipelines and textures. A command batch records work. A fence signals when submitted work has completed. Readbacks wait on a fence before mapping transfer memory. A GPU window owns its swapchain and cannot share an SDL renderer.

The compute path supports reusable buffers, explicit binding counts and multiple passes. Graphics passes can read compute buffers directly. Keep resources alive through recording and close children before the device. Close the device before shutting down any surrounding Fig session.

Use [GPU compute](gpu.md) for a runnable vector example and [programmable rendering](shaders.md) for a render example. Use the offscreen SDL video driver for headless Linux tests when supported. SDL still initializes its video subsystem.

The GPU extension is opt-in. Normal Fig applications do not create a GPU device. In a `gpuGame`, SDL 3.4 creates a GPU renderer on Fig’s device. This renderer alone presents the window. Fig wraps a submitted render target with the SDL GPU texture property and reuses that view until target close. Simple shapes, images, camera transforms, text, clipping and UI work through the same renderer. Render your effect before drawing the controls to keep the controls sharp. See [regression measurements](../PHASE_III_REGRESSION.md) for unactivated API performance.

## Minimal device probe

~~~nim
import fig/gpu

proc main() =
  let device = initGpu()
  defer: device.close()
  echo device.backend(), " / ", device.deviceName()
main()
~~~

A failed device creation raises `GpuError`. Probe compiled backends with `gpuDrivers()` and runtime support with `supportsDriver`. GPU calls and window management should stay on the owning main thread. Reuse pipelines and buffers to avoid repeated setup and transfer costs.
