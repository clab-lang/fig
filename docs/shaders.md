# Programmable rendering

Import `fig/gpu` and `fig/shaders` for SDL GPU rendering. The existing `fig` renderer continues to work independently. A GPU window is owned by the GPU device and cannot also have an SDL renderer.

## First effect

This example renders a gradient offscreen, applies a vignette and reads one pixel. Readback is explicit and synchronous.

```nim
import fig/gpu
import fig/shaders

proc main() =
  let device = initGpu()
  defer: device.close()
  let scene = device.loadGraphicsPipeline("phase3/shaders/fullscreen.vert.spv",
    "phase3/shaders/gradient.frag.spv")
  defer: scene.close()
  let effects = device.initEffects()
  defer: effects.close()
  let a = device.renderTarget(320,240)
  let b = device.renderTarget(320,240)
  defer: a.close()
  defer: b.close()
  let batch = device.beginBatch()
  try:
    batch.renderPass(scene,a,[],nil,[],3)
    batch.effect(effects,a,b,vignette,0.8'f32)
    let fence = batch.submit()
    try: fence.wait()
    finally: fence.close()
  finally: batch.close()
  echo b.readPixels()[0]

main()
```

Run `nim c --path:src -r examples/phase3/effect_demo.nim` from the repository root on a desktop. For an offscreen smoke test, add `-d:smokeTest` and set `SDL_VIDEODRIVER=offscreen`.

## Effects and passes

`initEffects(device)` owns a fullscreen pipeline and sampler. Close it before the device. `effect(batch,effects,source,target,kind,strength=1,time=0)` records a pass. Effects are `identity`, `grayscale`, `tint`, `pixelate`, `wave`, `blur`, `glow`, `vignette` and `noise`. Tint uses `tintColor=[r,g,b]`. Pixelation strength is a UV cell size. Wave strength is a UV displacement and time is its phase. Blur and glow use a small 3×3 kernel. Strength and time are interpreted by each effect.

Use distinct source and destination targets. Chain passes through intermediate targets in a batch. SDL handles transitions between passes. Targets are RGBA8, sampled with a clamped sampler. To resize an offscreen target, create a replacement and close the old one. `uploadPixels` explicitly uploads RGBA8 data. The optional `clip=[x,y,w,h]` argument to `renderPass` limits drawing to a scissor rectangle. A GPU window scales the presented image to its swapchain size.

## Custom shaders

`loadGraphicsPipeline(vertexPath,fragmentPath,...)` loads SPIR-V. `graphicsPipeline` accepts binary strings. Supply exact sampler, vertex storage buffer and uniform counts. Entry points default to `main`. The current pipeline uses triangle lists and vertex IDs, with optional vertex storage buffers. It does not configure vertex attributes or depth testing.

```nim
import fig/gpu
import fig/shaders

proc main() =
  let d = initGpu()
  defer: d.close()
  let p = d.loadGraphicsPipeline("phase3/shaders/fullscreen.vert.spv",
    "phase3/shaders/water.frag.spv",fragmentUniforms=1)
  defer: p.close()
  let target = d.renderTarget(320,240)
  defer: target.close()
  let batch = d.beginBatch()
  try:
    batch.renderPass(p,target,[],nil,[],3,
      fragmentParams=[uniformData([1'f32,0.12'f32,0,0])])
    let fence = batch.submit()
    try: fence.wait()
    finally: fence.close()
  finally: batch.close()

main()
```

Uniform slots are positional and must match shader metadata. `uniformData` copies a plain, 16-byte-padded block of up to 256 bytes. SPIR-V vertex storage uses set 0 and vertex uniforms set 1. Fragment samplers use set 2 and fragment uniforms set 3. See [toolchain](shader_toolchain.md).

## GPU windows and particles

Create a `gpuWindow`, then a `presentationPipeline` for that window. Present an offscreen target with `window.present(pipeline,target,sampler)`. Close the pipeline before the window. Do not use a GPU window as an SDL renderer window.

Compute buffers have graphics-storage-read usage. Bind them to a vertex shader in `renderPass` after a compute dispatch in the same batch. The particle showcase does this without a CPU readback. `cameraUniform` converts a Fig camera and viewport to a shader transform. The vertex shader must use that layout.

## Ownership and limitations

Close targets, samplers and pipelines before the device. Closing a resource while a batch is recording is rejected. SDL defers native releases for submitted work. `readPixels` synchronizes and copies RGBA8 pixels into host memory. Avoid it in the frame loop.

Errors raise `GpuError` for invalid layouts, lifetimes and backend failures. Shader counts must match the binary. Fig does not perform full SPIR-V reflection. GPU rendering is currently SPIR-V only. Vulkan was tested offscreen on Linux. Metal, D3D12, native desktop presentation and IME behavior need platform verification.

Simple shapes, text and UI remain on the SDL renderer. GPU rendering has explicit pipelines and camera transforms. In `gpuGame` the SDL GPU renderer presents the frame. Submit offscreen passes first, then call `window.drawTarget(scene, x, y, width, height)` with floating point screen coordinates. Draw controls last. Finish using each target before recording another write to it. The wrapper belongs to the target and closes with it. Use `onGameClose` to release persistent targets before the renderer. See [lesson 10](lessons.md#10-use-a-shader).
