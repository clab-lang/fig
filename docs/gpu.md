# Fig GPU compute

Import `fig/gpu` to create an SDL GPU device. SDL initializes its video subsystem even for compute-only use. No window is created. On this Linux machine use the offscreen driver when no display is available. A compatible GPU driver and shader binary are required. Fig never silently falls back to CPU execution.

```nim
import fig/gpu

proc main() =
  let device = initGpu()
  defer: device.close()
  let a = device.buffer([1'f32, 2, 3])
  defer: a.close()
  let b = device.buffer([4'f32, 5, 6])
  defer: b.close()
  let c = buffer[float32](device, 3)
  defer: c.close()
  let add = device.loadComputeShader("phase3/shaders/add.comp.spv", 2, 1)
  defer: add.close()
  add.dispatch([a,b], [c], [groupsFor(3,64),1,1])
  echo c.read()

main()
```

Run from the repository root with `nim c --path:src -r examples/phase3/vector_add.nim`. Linux headless runs can use `SDL_VIDEODRIVER=offscreen`. The shader binaries are included in the repository. See [shader toolchain](shader_toolchain.md) for rebuilding.

## Devices and ownership

`initGpu(driver="", format=defaultGpuFormat, debug=false)` chooses an available SDL backend. A driver such as `"vulkan"` requests that backend. `backend()`, `deviceName()` and `supports(format)` report the selected device. SDL does not expose portable physical-adapter selection. `gpuDrivers()` lists compiled backends, and `supportsDriver(name, format)` probes runtime support. These do not enumerate physical adapters. Device creation and invalid bindings raise `GpuError`.

Close buffers, kernels, transfers, fences and readback tickets before closing the device. Closing a device with live children raises an error. Use `defer` or `try/finally`. Close the device before shutting down a surrounding Fig session. GPU command recording is limited to one batch per device. Close or submit each batch even on exceptions.

## Buffers and layout

`buffer[T](device, count)` allocates storage. `device.buffer(data)` allocates and uploads. `upload(buffer, data, offset=0)` uses element offsets and waits for completion. `read(buffer, offset=0, count=-1)` waits for a download. `readAsync` returns a ticket with `ready()`, `read()` and `close()`. Reading or closing a ticket waits when needed. Transfer and copy regions must be four-byte aligned. Buffer sizes must fit SDL's 32-bit byte size.

GPU data must have an explicitly compatible layout. Scalars such as float32 and uint32 match common shader types. A pair of float32 values matches a std430 vec2 array. A vec3 array normally has a 16-byte stride. Nim objects, pointers, strings and sequences are not automatically shader layouts. Uniforms use std140, including 16-byte alignment for vectors and appropriate padding. Use explicit arrays of four 32-bit values for simple uniform blocks.

## Advanced recording

`beginBatch(device)` records multiple passes without waiting. Call `dispatch(batch, kernel, readOnly, readWrite, groups)` with exact binding counts and three workgroup counts. `pushUniform(batch, slot, value)` supplies a padded uniform block. `submit(batch)` returns a fence. Wait with `fence.wait()` or poll `fence.ready()`, then close it. Convenience `kernel.dispatch(...)` submits without waiting. Later reads are ordered after previous submissions.

`transferBuffer(device, bytes)` creates a reusable upload transfer. Write with `transfer.write(data)` before recording, then `batch.upload(transfer, buffer, bytes, offset)` uses byte offsets. `batch.copyBuffer(src,dst,sourceOffset,destOffset,bytes)` copies between distinct buffers. SDL manages transitions between passes. Do not close or modify resources during recording.

Shader creation requires explicit counts and local workgroup dimensions. Shader-side bounds checks are essential for partial groups. The supplied counts must match the shader. SPIR-V resource sets follow SDL conventions. Fig does not reflect or validate shader code beyond basic header and host-side binding checks.

## Errors and performance

Uploads and synchronous reads include queue synchronization. Reuse buffers and pipelines for repeated work. Small transfers can dominate execution time. Keep intermediate data on the GPU and use batches for dependent passes. See [GPU benchmarks](../GPU_BENCHMARKS.md) for measured crossover behavior. The tested backend is Vulkan on Linux. Metal and D3D12 shader formats and execution remain unverified.

## Scoped cleanup

Use `withGpuResource(name, createExpression)` inside `withGpu(device)` to close the new resource even on an exception. Nest scopes so the most recent resource closes first. A submitted batch is consumed. A fence is a completion signal, and closing it releases that signal without waiting. [Lesson 9](lessons.md#9-compute-on-the-gpu) shows how to read a result before leaving the scopes.
