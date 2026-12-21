## compare core and simple frame costs for matching tasks

import std/[os, strutils, times, json, math, tables]
import fig
const support = currentSourcePath().parentDir / "bench_support.h"
const glHeader = currentSourcePath().parentDir.parentDir / "audit/src/glinfo.h"
proc snapshot(c,b: ptr uint64) {.importc:"fig_snapshot",header:support.}
proc peakRss(): clong {.importc:"fig_peak_rss",header:support.}
proc finish(): cint {.importc:"audit_gl_finish",header:glHeader.}
proc glString(name: uint32): cstring {.importc:"audit_gl_string",header:glHeader.}
let layer = paramStr(1)
let mode = paramStr(2)
let n = parseInt(paramStr(3))
let frames = parseInt(paramStr(4))
const warmup = 30
let asset = "examples/simple/assets/checker.png"
var boxes = newSeq[Rect](n)
var centers = newSeq[Vec2](n)
for i in 0..<n:
  boxes[i] = rect((i*37) mod 1200,(i*71) mod 680,8,8)
  centers[i] = vec2(boxes[i].x,boxes[i].y)
var samples = newSeq[float64](frames)
var last, cpuStart, cpuElapsed, startup: float64
var calls0, bytes0, calls1, bytes1: uint64
var checksum = 0
var backend = "headless"
var gpu = "unavailable"
var frame = 0
let boot = seconds()

template measureStart() =
  if frame == 1: startup = seconds()-boot
  if frame == warmup:
    cpuStart = cpuTime()
    snapshot(addr calls0,addr bytes0)
  if frame >= warmup:
    let now = seconds()
    if frame > warmup and frame <= warmup+frames: samples[frame-warmup-1] = (now-last)*1000
    last = now
  inc frame

if mode == "headless":
  initialize(headless=true)
  if layer == "simple":
    var position = vec2(0,0)
    let velocity = vec2(1,2)
    simulate(hz=60, steps=frames+warmup+1):
      measureStart()
      for j in 0..<n:
        position += velocity * dt
        checksum += position.x.int
  else:
    var position = vec2(0,0)
    let velocity = vec2(1,2)
    let step = initFixedStep(60)
    for i in 0..<frames+warmup+1:
      measureStart()
      for j in 0..<n:
        position = position+velocity*step.step
        checksum += position.x.int
  snapshot(addr calls1,addr bytes1)
  cpuElapsed = cpuTime()-cpuStart
  shutdown()
  echo $(%*{"layer":layer,"mode":mode,"n":n,"frames":frames,"samples_ms":samples,
    "startup_ms":startup*1000,"cpu_s":cpuElapsed,"peak_kib":peakRss(),
    "allocation_calls":calls1-calls0,"requested_bytes":bytes1-bytes0,"checksum":checksum})
  quit()

if layer == "simple":
  var assetImage: FigImage
  var isGl = false
  gameWithFps(1280,720,"Phase II benchmark",0):
    if frame == 0:
      window.setVsync(false)
      backend = window.rendererName()
      isGl = backend == "opengl"
      if isGl and glString(0x1F01) != nil: gpu = $glString(0x1F01)
    if isGl: discard finish()
    measureStart()
    if frame > frames+warmup:
      snapshot(addr calls1,addr bytes1)
      cpuElapsed = cpuTime()-cpuStart
      stopGame()
    else:
      case mode
      of "empty": discard
      of "rect":
        background Black
        for r in boxes: rectangle(r,Green)
      of "circle":
        background Black
        for p in centers: circle(p,4,Green)
      of "batch":
        background Black
        batchRectangles(boxes,Green)
      of "texture":
        background Black
        if assetImage == nil: assetImage = image(asset)
        for p in centers: draw(assetImage,p)
      of "input":
        for i in 0..<n:
          input.update(Event(kind:keyDown,code:4))
          if held(keyA): inc checksum
          input.update(Event(kind:keyUp,code:4))
      of "fixed":
        background Black
        discard dt
        var sim = initSimulation(60)
        for i in 0..<n:
          checksum += sim.advance(1/60)
      of "text":
        background Black
        for i in 0..<n: text("Score: 100",20,20,White)
      of "cache":
        for i in 0..<n:
          if image(asset) != nil: inc checksum
      of "load":
        for i in 0..<n:
          let img = image(asset)
          img.close()
      else: raise newException(ValueError,"Unknown mode")
else:
  initialize()
  let w = setMode(1280,720,"Phase II benchmark")
  w.setVsync(false)
  var input: Input
  var event: Event
  var texture: Texture
  var imageCache = initTable[string, Texture]()
  var font: Font
  var label: Texture
  var labelW, labelH: int
  if mode in ["texture","cache"]:
    let s = loadImage(asset)
    texture = w.newTexture(s)
    if mode == "cache": imageCache[asset] = texture
    s.close()
  if mode == "text":
    font = loadFont("src/fig/assets/NotoSans-Regular.ttf",20)
    let s = font.renderText("Score: 100",White)
    let sz = s.size()
    labelW = sz.w
    labelH = sz.h
    label = w.newTexture(s)
    s.close()
  backend = w.rendererName()
  let isGl = backend == "opengl"
  if isGl and glString(0x1F01) != nil: gpu = $glString(0x1F01)
  while frame <= frames+warmup:
    if isGl: discard finish()
    measureStart()
    if frame > frames+warmup: break
    input.beginFrame()
    while pollEvent(event): input.update(event)
    case mode
    of "empty": discard
    of "rect":
      w.fill(Black)
      for r in boxes: draw.rectangle(w,Green,r,true)
    of "circle":
      w.fill(Black)
      for p in centers: draw.circle(w,Green,p,4,true)
    of "batch":
      w.fill(Black)
      rectangles(w,Green,boxes)
    of "texture":
      w.fill(Black)
      for p in centers: texture.blit(p.x,p.y,32,32)
    of "input":
      for i in 0..<n:
        input.update(Event(kind:keyDown,code:4))
        if input.held(keyA): inc checksum
        input.update(Event(kind:keyUp,code:4))
    of "fixed":
      w.fill(Black)
      var step = initFixedStep(60)
      for i in 0..<n:
        checksum += step.advance(1/60)
    of "text":
      w.fill(Black)
      for i in 0..<n: label.blit(20,20,labelW,labelH)
    of "cache":
      for i in 0..<n:
        if imageCache.getOrDefault(asset) != nil: inc checksum
    of "load":
      for i in 0..<n:
        let s = loadImage(asset)
        let t = w.newTexture(s)
        t.close()
        s.close()
    else: raise newException(ValueError,"Unknown mode")
    w.flip()
  snapshot(addr calls1,addr bytes1)
  cpuElapsed = cpuTime()-cpuStart
  if label != nil: label.close()
  if font != nil: font.close()
  if texture != nil: texture.close()
  w.close()
  shutdown()
echo $(%*{"layer":layer,"mode":mode,"n":n,"frames":frames,"samples_ms":samples,
  "startup_ms":startup*1000,"backend":backend,"gpu":gpu,"cpu_s":cpuElapsed,"peak_kib":peakRss(),"allocation_calls":calls1-calls0,
  "requested_bytes":bytes1-bytes0,"checksum":checksum})
