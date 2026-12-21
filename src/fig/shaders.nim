## optional SDL GPU rendering. render targets and pipelines belong to one device.
import std/[os, typetraits]
import ./[gpu, display, simple]
const shaderDir = currentSourcePath().parentDir
{.passC: "-I\"" & shaderDir & "\"".}
const hdr = "shader_bridge.h"
const fullscreenCode = staticRead(shaderDir / "shader_assets" / "fullscreen.vert.spv")
const effectsCode = staticRead(shaderDir / "shader_assets" / "effects.frag.spv")

const fullscreenMetal = staticRead(shaderDir / "shader_assets" / "fullscreen.vert.msl")
const effectsMetal = staticRead(shaderDir / "shader_assets" / "effects.frag.msl")

type
  RenderTarget* = ref object
    view: Texture
    p: pointer
    device: GpuDevice
    w, h: int
  Sampler* = ref object
    p: pointer
    device: GpuDevice
  GpuWindow* = ref object
    p: pointer
    device: GpuDevice
    pipelines: int
  GraphicsPipeline* = ref object
    p: pointer
    device: GpuDevice
    window: GpuWindow
    samplers, vertexBuffers, vertexUniforms, fragmentUniforms: int
  UniformData* = object
    bytes: array[256, byte]
    size: uint32
  Effect* = enum
    identity, grayscale, tint, pixelate, wave, blur, glow, vignette, noise
  Effects* = ref object
    pipeline: GraphicsPipeline
    sampler*: Sampler

proc targetRaw(d: pointer, w,h: uint32): pointer {.importc:"fs_target", header:hdr.}
proc samplerRaw(d: pointer, linear: bool): pointer {.importc:"fs_sampler", header:hdr.}
proc shaderRaw(d,code: pointer, size: csize_t, entry: cstring, fragment: bool,
               samplers,storage,uniforms,format: uint32): pointer {.importc:"fs_shader", header:hdr.}
proc pipelineRaw(d,vs,fs,window: pointer): pointer {.importc:"fs_pipeline", header:hdr.}
proc releaseShader(d,p: pointer) {.importc:"SDL_ReleaseGPUShader", header:"<SDL3/SDL_gpu.h>".}
proc releaseTarget(d,p: pointer) {.importc:"SDL_ReleaseGPUTexture", header:"<SDL3/SDL_gpu.h>".}
proc releaseSampler(d,p: pointer) {.importc:"SDL_ReleaseGPUSampler", header:"<SDL3/SDL_gpu.h>".}
proc releasePipeline(d,p: pointer) {.importc:"SDL_ReleaseGPUGraphicsPipeline", header:"<SDL3/SDL_gpu.h>".}
proc windowRaw(d: pointer, title: cstring, w,h: cint): pointer {.importc:"fs_window", header:hdr.}
proc closeWindowRaw(d,w: pointer) {.importc:"fs_close_window", header:hdr.}
proc presentRaw(d,w,p,t,s: pointer): bool {.importc:"fs_present", header:hdr.}
proc resizeRaw(w: pointer, x,y: cint): bool {.importc:"SDL_SetWindowSize", header:"<SDL3/SDL.h>".}
proc renderRaw(cmd,pipe,target: pointer, textures: ptr pointer, nt: uint32, sampler: pointer,
               buffers: ptr pointer, nb,vertices,instances: uint32,
               r,g,b,a: float32, clear: bool, cx,cy,cw,ch: cint): bool {.importc:"fs_render", header:hdr.}
proc vertexUniform(cmd: pointer, slot: uint32, data: pointer, size: uint32)
  {.importc:"SDL_PushGPUVertexUniformData", header:"<SDL3/SDL_gpu.h>".}
proc fragmentUniform(cmd: pointer, slot: uint32, data: pointer, size: uint32)
  {.importc:"SDL_PushGPUFragmentUniformData", header:"<SDL3/SDL_gpu.h>".}
proc downloadRaw(cmd,t,transfer: pointer, w,h,pitch: uint32): bool {.importc:"fs_download", header:hdr.}
proc downloadTransfer(d: pointer, size: uint32): pointer {.importc:"fs_download_transfer", header:hdr.}
proc mapRaw(d,t: pointer, cycle: bool): pointer {.importc:"fg_map", header:"gpu_bridge.h".}
proc unmapRaw(d,t: pointer) {.importc:"fg_unmap", header:"gpu_bridge.h".}
proc releaseTransfer(d,t: pointer) {.importc:"SDL_ReleaseGPUTransferBuffer", header:"<SDL3/SDL_gpu.h>".}
proc sdlErrorRaw(): cstring {.importc:"SDL_GetError", header:"<SDL3/SDL.h>".}

proc failShader(message: string) {.noreturn.} =
  raise newException(GpuError,message)
proc checked(p: pointer, operation: string): pointer =
  if p == nil: failShader(operation & ": " & $sdlErrorRaw())
  p
proc ok(value: bool, operation: string) =
  if not value: failShader(operation & ": " & $sdlErrorRaw())
proc valid(t: RenderTarget, d: GpuDevice) =
  if t == nil or t.p == nil or t.device != d: failShader("Invalid render target or device")
proc valid(s: Sampler, d: GpuDevice) =
  if s == nil or s.p == nil or s.device != d: failShader("Invalid sampler or device")

proc renderTarget*(d: GpuDevice, width,height: int): RenderTarget =
  ## allocate a device image for an offscreen pass
  d.requireIdleRecording()
  if width <= 0 or height <= 0 or width > 16384 or height > 16384:
    failShader("Invalid render target dimensions")
  let p = checked(targetRaw(d.nativeDeviceHandle(),width.uint32,height.uint32),"Create render target")
  d.retainGpuChild()
  RenderTarget(p:p,device:d,w:width,h:height)
proc size*(t: RenderTarget): tuple[w,h: int] =
  ## read width and height
  if t == nil or t.p == nil: failShader("Render target is closed")
  (t.w,t.h)
proc close*(t: RenderTarget) =
  ## destroy the renderer view before freeing its underlying image
  if t == nil or t.p == nil: return
  t.device.requireIdleRecording()
  if t.view != nil:
    t.view.close()
    t.view = nil
  releaseTarget(t.device.nativeDeviceHandle(),t.p)
  t.p = nil
  t.device.releaseGpuChild()
proc sampler*(d: GpuDevice, linear = true): Sampler =
  ## choose how to sample pixels between texel centers
  d.requireIdleRecording()
  let p = checked(samplerRaw(d.nativeDeviceHandle(),linear),"Create sampler")
  d.retainGpuChild()
  Sampler(p:p,device:d)
proc close*(s: Sampler) =
  ## release the sampling rules after recording the last draw
  if s == nil or s.p == nil: return
  s.device.requireIdleRecording()
  releaseSampler(s.device.nativeDeviceHandle(),s.p)
  s.p = nil
  s.device.releaseGpuChild()
proc gpuWindow*(d: GpuDevice, width,height: int, title: string): GpuWindow =
  ## open a window whose presentation belongs to this device
  d.requireIdleRecording()
  if width <= 0 or height <= 0: failShader("Invalid window size")
  let p = checked(windowRaw(d.nativeDeviceHandle(),title.cstring,width.cint,height.cint),"Claim GPU window")
  d.retainGpuChild()
  GpuWindow(p:p,device:d)
proc close*(w: GpuWindow) =
  ## release the swapchain after closing pipelines tied to this window
  if w == nil or w.p == nil: return
  if w.pipelines != 0: failShader("Close swapchain pipelines before the window")
  w.device.requireIdleRecording()
  closeWindowRaw(w.device.nativeDeviceHandle(),w.p)
  w.p = nil
  w.device.releaseGpuChild()
proc resize*(w: GpuWindow, width,height: int) =
  ## request new window dimensions
  if w == nil or w.p == nil or width <= 0 or height <= 0: failShader("Invalid window resize")
  ok(resizeRaw(w.p,width.cint,height.cint),"Resize GPU window")

proc graphicsPipeline*(d: GpuDevice, vertexCode, fragmentCode: string,
                       samplers = 0, vertexBuffers = 0,
                       vertexUniforms = 0, fragmentUniforms = 0,
                       window: GpuWindow = nil,
                       vertexEntry = "main", fragmentEntry = "main", format = spirv): GraphicsPipeline =
  ## combine compiled shader stages with their resource layout
  d.requireIdleRecording()
  if not d.supports(format): failShader("Graphics shader format unsupported by device")
  if samplers notin 0..8 or vertexBuffers notin 0..8 or vertexUniforms notin 0..4 or fragmentUniforms notin 0..4:
    failShader("Invalid graphics binding layout")
  for code in [vertexCode,fragmentCode]:
    if code.len == 0: failShader("Empty graphics shader")
    if format == spirv and (code.len < 20 or code.len mod 4 != 0 or code[0..3] != "\x03\x02\x23\x07"):
      failShader("Invalid SPIR-V shader")
  if window != nil and (window.p == nil or window.device != d): failShader("Invalid GPU window")
  let dev = d.nativeDeviceHandle()
  let vs = checked(shaderRaw(dev,unsafeAddr vertexCode[0],vertexCode.len.csize_t,
      vertexEntry.cstring,false,0,vertexBuffers.uint32,vertexUniforms.uint32,shaderFormatFlag(format)),"Create vertex shader")
  defer: releaseShader(dev,vs)
  let fs = checked(shaderRaw(dev,unsafeAddr fragmentCode[0],fragmentCode.len.csize_t,
      fragmentEntry.cstring,true,samplers.uint32,0,fragmentUniforms.uint32,shaderFormatFlag(format)),"Create fragment shader")
  defer: releaseShader(dev,fs)
  let p = checked(pipelineRaw(dev,vs,fs,if window == nil: nil else: window.p),"Create graphics pipeline")
  d.retainGpuChild()
  if window != nil: inc window.pipelines
  GraphicsPipeline(p:p,device:d,window:window,samplers:samplers,vertexBuffers:vertexBuffers,
                   vertexUniforms:vertexUniforms,fragmentUniforms:fragmentUniforms)
proc loadGraphicsPipeline*(d: GpuDevice, vertexPath, fragmentPath: string,
                           samplers = 0, vertexBuffers = 0,
                           vertexUniforms = 0, fragmentUniforms = 0,
                           window: GpuWindow = nil): GraphicsPipeline =
  ## read both shader stages from disk and build a pipeline
  if not d.supports(spirv) and d.supports(metalSource):
    let vertexMetal = vertexPath.changeFileExt("msl")
    let fragmentMetal = fragmentPath.changeFileExt("msl")
    if not fileExists(vertexMetal) or not fileExists(fragmentMetal):
      failShader("Metal shader sidecar missing")
    d.graphicsPipeline(readFile(vertexMetal),readFile(fragmentMetal),samplers,vertexBuffers,
      vertexUniforms,fragmentUniforms,window,"main0","main0",metalSource)
  else:
    d.graphicsPipeline(readFile(vertexPath),readFile(fragmentPath),samplers,vertexBuffers,
                       vertexUniforms,fragmentUniforms,window)
proc close*(p: GraphicsPipeline) =
  ## release compiled stages and unlink the pipeline from its window
  if p == nil or p.p == nil: return
  p.device.requireIdleRecording()
  releasePipeline(p.device.nativeDeviceHandle(),p.p)
  p.p = nil
  if p.window != nil: dec p.window.pipelines
  p.device.releaseGpuChild()

proc uniformData*[T](value: T): UniformData =
  ## pack a parameter block for a graphics stage
  when not supportsCopyMem(T): {.error: "Uniforms must be plain copyable data".}
  if sizeof(T) <= 0 or sizeof(T) > 256 or sizeof(T) mod 16 != 0:
    failShader("Uniform data must be 16-byte padded and at most 256 bytes")
  result.size = sizeof(T).uint32
  copyMem(addr result.bytes[0],unsafeAddr value,sizeof(T))

proc renderPass*(batch: Batch, pipeline: GraphicsPipeline, target: RenderTarget,
                 textures: openArray[RenderTarget], sample: Sampler,
                 buffers: openArray[GpuBuffer], vertices: int, instances = 1,
                 vertexParams: openArray[UniformData] = [],
                 fragmentParams: openArray[UniformData] = [],
                 clear = true, color = [0'f32,0,0,1],
                 clip = [0,0,0,0]) =
  ## record a draw into the target using the supplied bindings
  let d = batch.deviceOf()
  target.valid(d)
  if pipeline == nil or pipeline.p == nil or pipeline.device != d or pipeline.window != nil:
    failShader("Invalid offscreen graphics pipeline")
  if textures.len != pipeline.samplers or buffers.len != pipeline.vertexBuffers or
     vertexParams.len != pipeline.vertexUniforms or fragmentParams.len != pipeline.fragmentUniforms:
    failShader("Graphics binding count mismatch")
  if vertices <= 0 or instances <= 0 or vertices.uint64 > high(uint32).uint64 or instances.uint64 > high(uint32).uint64:
    failShader("Invalid draw count")
  if textures.len > 0: sample.valid(d)
  var tex, buf: array[8,pointer]
  for i,t in textures:
    t.valid(d)
    if t == target: failShader("Cannot sample the current render target")
    tex[i] = t.p
  for i,b in buffers: buf[i] = b.nativeBufferHandle(d)
  if clip != [0,0,0,0] and (clip[0] < 0 or clip[1] < 0 or clip[2] <= 0 or clip[3] <= 0 or
      clip[0] > target.w-clip[2] or clip[1] > target.h-clip[3]):
    failShader("Scissor must be inside the render target")
  let cmd = batch.nativeBatchHandle()
  for i,u in vertexParams:
    if u.size == 0: failShader("Empty vertex uniform")
    vertexUniform(cmd,i.uint32,unsafeAddr u.bytes[0],u.size)
  for i,u in fragmentParams:
    if u.size == 0: failShader("Empty fragment uniform")
    fragmentUniform(cmd,i.uint32,unsafeAddr u.bytes[0],u.size)
  ok(renderRaw(cmd,pipeline.p,target.p,addr tex[0],textures.len.uint32,
               if sample == nil: nil else: sample.p,
               addr buf[0],buffers.len.uint32,vertices.uint32,instances.uint32,
               color[0],color[1],color[2],color[3],clear,
               clip[0].cint,clip[1].cint,clip[2].cint,clip[3].cint),"Record render pass")

proc clearTarget*(batch: Batch, target: RenderTarget, color: array[4,float32]) =
  ## record a solid background for the target
  target.valid(batch.deviceOf())
  ok(renderRaw(batch.nativeBatchHandle(),nil,target.p,nil,0,nil,nil,0,0,0,
               color[0],color[1],color[2],color[3],true,0,0,0,0),"Clear render target")

proc present*(window: GpuWindow, pipeline: GraphicsPipeline, source: RenderTarget, sample: Sampler) =
  ## display a source image through the window pipeline
  if window == nil or window.p == nil: failShader("GPU window is closed")
  let d = window.device
  d.requireIdleRecording()
  source.valid(d)
  sample.valid(d)
  if pipeline == nil or pipeline.p == nil or pipeline.window != window or pipeline.samplers != 1 or
     pipeline.vertexBuffers != 0 or pipeline.vertexUniforms != 0 or pipeline.fragmentUniforms != 1:
    failShader("Presentation requires the fullscreen effect pipeline for this window")
  ok(presentRaw(d.nativeDeviceHandle(),window.p,pipeline.p,source.p,sample.p),"Present GPU window")

proc readPixels*(target: RenderTarget): seq[uint8] =
  ## explicit synchronous RGBA8 readback in top-to-bottom row order.
  if target == nil or target.p == nil: failShader("Render target is closed")
  let d = target.device
  d.requireIdleRecording()
  let pitch = ((target.w+63) div 64)*64
  let bytes = pitch.uint64*target.h.uint64*4
  if bytes > high(uint32).uint64: failShader("Readback is too large")
  let dev = d.nativeDeviceHandle()
  let transfer = checked(downloadTransfer(dev,bytes.uint32),"Create pixel readback")
  d.retainGpuChild()
  defer:
    releaseTransfer(dev,transfer)
    d.releaseGpuChild()
  let batch = d.beginBatch()
  try:
    ok(downloadRaw(batch.nativeBatchHandle(),target.p,transfer,target.w.uint32,target.h.uint32,pitch.uint32),
       "Record pixel download")
    let fence = batch.submit()
    try: fence.wait()
    finally: fence.close()
  finally: batch.close()
  let p = checked(mapRaw(dev,transfer,false),"Map pixel readback")
  try:
    result = newSeq[uint8](target.w*target.h*4)
    for y in 0..<target.h:
      copyMem(addr result[y*target.w*4],cast[pointer](cast[uint](p)+(y*pitch*4).uint),target.w*4)
  finally: unmapRaw(dev,transfer)

proc builtinPipeline(d: GpuDevice, window: GpuWindow = nil): GraphicsPipeline =
  if d.supports(spirv):
    d.graphicsPipeline(fullscreenCode,effectsCode,samplers=1,fragmentUniforms=1,window=window)
  else:
    d.graphicsPipeline(fullscreenMetal,effectsMetal,samplers=1,fragmentUniforms=1,window=window,
      vertexEntry="main0",fragmentEntry="main0",format=metalSource)

proc initEffects*(d: GpuDevice): Effects =
  ## build reusable resources for fullscreen effects
  let pipe = d.builtinPipeline()
  try:
    let s = d.sampler()
    Effects(pipeline:pipe,sampler:s)
  except:
    pipe.close()
    raise
proc close*(effects: Effects) =
  ## release the shared fullscreen pipeline and its sampler
  if effects == nil: return
  effects.pipeline.close()
  effects.sampler.close()
proc effect*(batch: Batch, effects: Effects, source,target: RenderTarget, kind: Effect,
             strength = 1'f32, time = 0'f32, tintColor = [1'f32,1,1]): void =
  ## record a filter from one image into a separate target
  if effects == nil: failShader("Effects are closed")
  let params = if kind == tint:
    [kind.ord.float32,tintColor[0],tintColor[1],tintColor[2]]
  else:
    [kind.ord.float32,strength,time,0'f32]
  batch.renderPass(effects.pipeline,target,[source],effects.sampler,[],3,
                   fragmentParams=[uniformData(params)])
proc presentationPipeline*(d: GpuDevice, w: GpuWindow): GraphicsPipeline =
  ## build a pipeline matching the window pixel format
  d.builtinPipeline(w)

import ./camera
proc cameraUniform*(camera: Camera, width,height: int): UniformData =
  ## map world coordinates to GPU clip coordinates for a top-left-origin viewport.
  if width <= 0 or height <= 0: failShader("Invalid camera viewport")
  discard camera.worldToScreen(camera.position)
  let x = 2'f32*camera.zoom/width.float32
  let y = -2'f32*camera.zoom/height.float32
  uniformData([x,y,-1'f32-camera.position.x*x,1'f32-camera.position.y*y])

proc uploadPixelsRaw(cmd,t,transfer: pointer, w,h,pitch: uint32): bool
  {.importc:"fs_upload", header:hdr.}
proc uploadTransfer(d: pointer, size: uint32, download: bool): pointer
  {.importc:"fg_transfer", header:"gpu_bridge.h".}

proc uploadPixels*(target: RenderTarget, rgba: openArray[uint8]) =
  ## upload tightly packed, top-to-bottom RGBA8 pixels and wait for completion.
  if target == nil or target.p == nil: failShader("Render target is closed")
  let d = target.device
  d.requireIdleRecording()
  if rgba.len != target.w*target.h*4: failShader("Pixel data size does not match target")
  # SDL's Metal upload path uses the destination width for its row stride.
  let pitch = if d.backend() == "metal": target.w else: ((target.w+63) div 64)*64
  let bytes = pitch.uint64*target.h.uint64*4
  if bytes > high(uint32).uint64: failShader("Pixel upload is too large")
  let dev = d.nativeDeviceHandle()
  let transfer = checked(uploadTransfer(dev,bytes.uint32,false),"Create pixel upload")
  d.retainGpuChild()
  defer:
    releaseTransfer(dev,transfer)
    d.releaseGpuChild()
  let p = checked(mapRaw(dev,transfer,true),"Map pixel upload")
  try:
    for y in 0..<target.h:
      copyMem(cast[pointer](cast[uint](p)+(y*pitch*4).uint),unsafeAddr rgba[y*target.w*4],target.w*4)
  finally: unmapRaw(dev,transfer)
  let batch = d.beginBatch()
  try:
    ok(uploadPixelsRaw(batch.nativeBatchHandle(),target.p,transfer,target.w.uint32,
                       target.h.uint32,pitch.uint32),"Record pixel upload")
    let fence = batch.submit()
    try: fence.wait()
    finally: fence.close()
  finally: batch.close()

proc rendererRaw(device,window: pointer): pointer {.importc:"fs_renderer",header:hdr.}
proc wrapRaw(renderer,device,texture: pointer,w,h: cint): pointer {.importc:"fs_wrap",header:hdr.}

proc openUnified(device: var GpuDevice,w,h: int,title: string): Window =
  device = initGpu()
  device.retainGpuChild()
  let handle = device.nativeDeviceHandle()
  backendWindow(w,h,title,proc(win: pointer): pointer = rendererRaw(handle,win))

proc finishUnified(device: GpuDevice) =
  if device != nil:
    device.releaseGpuChild()
    device.close()

template gpuGame*(w,h: int,title: string,body: untyped) =
  ## run simple drawing and explicit gpu passes on one device with sdl 3.4
  block:
    # give frame locals a real closure environment even in a top level game
    proc runUnified() =
      var gpuDevice {.inject.}: GpuDevice
      gameWithBackend(openUnified(gpuDevice,w,h,title),finishUnified(gpuDevice),60.0,body)
    runUnified()

proc drawTarget*(window: Window,target: RenderTarget,x,y,w,h: float) =
  ## draw a submitted image without a host copy and reuse its view next frame
  discard target.size()
  target.device.requireIdleRecording()
  if target.view == nil:
    let p = checked(wrapRaw(window.rendererPtr(),target.device.nativeDeviceHandle(),
      target.p,target.w.cint,target.h.cint),"Wrap GPU texture")
    target.view = window.adoptTexture(p)
  if not target.view.belongsTo(window): failShader("Target belongs to another window")
  target.view.blit(x,y,w,h)
