## check gpu rendering

import std/[unittest, math]
import fig/gpu
import fig/shaders
import fig/[camera, geometry]

const dir = "phase3/shaders/"
proc gradient(d: GpuDevice): GraphicsPipeline =
  d.loadGraphicsPipeline(dir & "fullscreen.vert.spv",dir & "gradient.frag.spv")
proc channel(p: seq[uint8], w,x,y,c: int): int = p[(y*w+x)*4+c].int

suite "GPU rendering":
  test "deterministic image, uniforms, multiple passes and resize":
    let d = initGpu()
    defer: d.close()
    let pipe = d.gradient()
    defer: pipe.close()
    let effects = d.initEffects()
    defer: effects.close()
    for (w,h) in [(16,12),(31,19)]:
      let source = d.renderTarget(w,h)
      let gray = d.renderTarget(w,h)
      let tinted = d.renderTarget(w,h)
      try:
        let batch = d.beginBatch()
        try:
          batch.renderPass(pipe,source,[],nil,[],3)
          batch.effect(effects,source,gray,grayscale)
          batch.effect(effects,gray,tinted,tint,tintColor=[0.5'f32,1,0.25])
          let f = batch.submit()
          try: f.wait()
          finally: f.close()
        finally: batch.close()
        let original = source.readPixels()
        let result = tinted.readPixels()
        check original.len == w*h*4
        check abs(channel(original,w,0,0,0).float - 255*0.5/w.float) <= 3
        check abs(channel(original,w,0,0,1).float - 255*0.5/h.float) <= 3
        for y in 0..<h:
          for x in 0..<w:
            let r = channel(original,w,x,y,0).float
            let g = channel(original,w,x,y,1).float
            let b = channel(original,w,x,y,2).float
            let lum = 0.2126*r+0.7152*g+0.0722*b
            check abs(channel(result,w,x,y,0).float-lum*0.5) <= 3
            check abs(channel(result,w,x,y,1).float-lum) <= 3
            check abs(channel(result,w,x,y,2).float-lum*0.25) <= 3
      finally: tinted.close(); gray.close(); source.close()

  test "all built-in effects and invalid bindings":
    let d = initGpu()
    defer: d.close()
    let pipe = d.gradient()
    defer: pipe.close()
    let effects = d.initEffects()
    defer: effects.close()
    let a = d.renderTarget(23,17)
    let b = d.renderTarget(23,17)
    try:
      let batch = d.beginBatch()
      try:
        batch.renderPass(pipe,a,[],nil,[],3)
        expect GpuError: batch.effect(effects,a,a,blur)
        for effect in [identity,grayscale,tint,pixelate,wave,blur,glow,vignette,noise]:
          batch.effect(effects,a,b,effect,0.2'f32,0.5'f32)
        let f = batch.submit()
        try: f.wait()
        finally: f.close()
      finally: batch.close()
      check b.readPixels().len == 23*17*4
      expect GpuError: d.close()
      expect GpuError: discard d.graphicsPipeline("bad","bad")
    finally: b.close(); a.close()

  test "compute buffer feeds vertex shader without readback":
    let d = initGpu()
    defer: d.close()
    let p = d.loadGraphicsPipeline(dir & "particles.vert.spv",dir & "particles.frag.spv",vertexBuffers=1)
    defer: p.close()
    let positions = d.buffer([[-0.5'f32,0'f32],[0.5'f32,0'f32]])
    defer: positions.close()
    let target = d.renderTarget(400,320)
    defer: target.close()
    let batch = d.beginBatch()
    try:
      batch.renderPass(p,target,[],nil,[GpuBuffer(positions)],6,instances=2)
      let f = batch.submit()
      try: f.wait()
      finally: f.close()
    finally: batch.close()
    let pixels = target.readPixels()
    check channel(pixels,400,100,160,2) > 200
    check channel(pixels,400,200,160,2) == 0

  test "compute to render with camera and GPU window resize":
    let d = initGpu()
    defer: d.close()
    let compute = d.loadComputeShader(dir & "bounce.comp.spv",1,1,uniforms=1)
    defer: compute.close()
    let pipe = d.loadGraphicsPipeline(dir & "world_particles.vert.spv",dir & "particles.frag.spv",
                                      vertexBuffers=1,vertexUniforms=1)
    defer: pipe.close()
    let src = d.buffer([[20'f32,20,20,0]])
    defer: src.close()
    let dst = buffer[array[4,float32]](d,1)
    defer: dst.close()
    let target = d.renderTarget(100,100)
    defer: target.close()
    let batch = d.beginBatch()
    try:
      batch.pushUniform(0,[1'f32,100,100,0])
      batch.dispatch(compute,[src],[dst],[1,1,1])
      batch.renderPass(pipe,target,[],nil,[GpuBuffer(dst)],6,instances=1,
        vertexParams=[cameraUniform(initCamera(vec2(10,0)),100,100)])
      let fence = batch.submit()
      try: fence.wait()
      finally: fence.close()
    finally: batch.close()
    let pixels = target.readPixels()
    check channel(pixels,100,30,20,2) > 200
    check channel(pixels,100,20,20,2) == 0

  test "offscreen swapchain presentation and resize":
    let d = initGpu()
    defer: d.close()
    let window = d.gpuWindow(160,120,"GPU test")
    defer: window.close()
    let pipe = d.presentationPipeline(window)
    defer: pipe.close()
    let sample = d.sampler()
    defer: sample.close()
    let target = d.renderTarget(160,120)
    defer: target.close()
    let batch = d.beginBatch()
    try:
      batch.clearTarget(target,[0.1'f32,0.2,0.3,1])
      let fence = batch.submit()
      fence.close()
    finally: batch.close()
    window.present(pipe,target,sample)
    window.resize(240,180)
    window.present(pipe,target,sample)
    expect GpuError: window.close()

  test "RGBA upload and scissor":
    let d = initGpu()
    defer: d.close()
    let source = d.renderTarget(7,5)
    let target = d.renderTarget(7,5)
    let effects = d.initEffects()
    defer: source.close()
    defer: target.close()
    defer: effects.close()
    var pixels = newSeq[uint8](7*5*4)
    for i in 0..<7*5:
      pixels[i*4] = 255
      pixels[i*4+3] = 255
    source.uploadPixels(pixels)
    check source.readPixels() == pixels
    let pipe = d.loadGraphicsPipeline(dir & "fullscreen.vert.spv",dir & "gradient.frag.spv")
    defer: pipe.close()
    let batch = d.beginBatch()
    try:
      batch.renderPass(pipe,target,[],nil,[],3,clip=[2,1,3,3])
      let fence = batch.submit()
      try: fence.wait()
      finally: fence.close()
    finally: batch.close()
    let clipped = target.readPixels()
    check channel(clipped,7,0,0,3) == 255
    check channel(clipped,7,3,2,2) > 0
    check channel(clipped,7,0,0,2) == 0

  test "identity, wave, blur and vignette pixel values":
    let d = initGpu()
    defer: d.close()
    let a = d.renderTarget(8,8)
    let b = d.renderTarget(8,8)
    let effects = d.initEffects()
    defer: a.close()
    defer: b.close()
    defer: effects.close()
    var original = newSeq[uint8](8*8*4)
    for i in 0..<64:
      original[i*4] = 80
      original[i*4+1] = 100
      original[i*4+2] = 120
      original[i*4+3] = 255
    a.uploadPixels(original)
    for kind in [identity,wave,blur,vignette]:
      let batch = d.beginBatch()
      try:
        batch.effect(effects,a,b,kind,if kind == vignette: 1'f32 else: 0'f32)
        let fence = batch.submit()
        try: fence.wait()
        finally: fence.close()
      finally: batch.close()
      let result = b.readPixels()
      for y in 0..<8:
        for x in 0..<8:
          let dx = (x.float+0.5)/8-0.5
          let dy = (y.float+0.5)/8-0.5
          let factor = if kind == vignette: max(0.0,1-2*(dx*dx+dy*dy)) else: 1.0
          check abs(channel(result,8,x,y,0).float-80*factor) <= 3
          check abs(channel(result,8,x,y,2).float-120*factor) <= 3

import fig
import fig/ui
from fig/core import isInitialized

proc pixelAtWindow(s: Surface, w: Window, x,y: int): Color =
  let logical = w.size()
  let physical = w.pixelSize()
  s.pixel(x*physical.w div logical.w, y*physical.h div logical.h)

suite "shared renderer":
  test "gpu texture, camera, ui and clip across frames":
    var t: RenderTarget
    var speed = 1.0
    var frame = 0
    gpuGame(240,160,"test"):
      if t == nil:
        t = gpuDevice.renderTarget(64,64)
        onGameClose(proc() = t.close())
      let batch = gpuDevice.beginBatch()
      batch.clearTarget(t,[0'f32,1,0,1])
      batch.submit().close()
      background Black
      window.drawTarget(t,0,0,240,160)
      slider("Speed",speed,0,10)
      withCamera(initCamera(vec2(10,10))):
        circle(80,100,10,Red)
      text("Fig",10,120)
      let pixels = window.capture()
      withClip(rect(120,80,10,15)):
        rectangle(110,70,40,40,Blue)
      let clipped = window.capture()
      check clipped.pixelAtWindow(window,125,85).b == 255
      check clipped.pixelAtWindow(window,115,85).g == 255
      clipped.close()
      check pixels.pixelAtWindow(window,70,90).r == 255 and pixels.pixelAtWindow(window,180,90).g == 255
      pixels.close()
      inc frame
      if frame == 3: stopGame()

  test "exception releases a wrapped target before the renderer":
    expect ValueError:
      gpuGame(96,96,"cleanup"):
        let target = gpuDevice.renderTarget(8,8)
        onGameClose(proc() = target.close())
        let commands = gpuDevice.beginBatch()
        commands.clearTarget(target,[1'f32,0,0,1])
        commands.submit().close()
        window.drawTarget(target,0,0,96,96)
        raise newException(ValueError,"intentional")
    check not isInitialized()
