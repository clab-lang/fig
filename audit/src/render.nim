## run the render diagnostic for the original performance audit

import std/[os, strutils, times, json]
import fig
const glHeader = currentSourcePath().parentDir / "glinfo.h"
proc glString(name: uint32): cstring {.importc:"audit_gl_string",header:glHeader.}
proc finish(): cint {.importc:"audit_gl_finish",header:glHeader.}
proc memory(): int =
  result = -1
  when defined(linux):
    for line in lines("/proc/self/status"):
      if line.startsWith("VmHWM:"): return parseInt(line.splitWhitespace()[1])
let mode = paramStr(1)
let n = parseInt(paramStr(2))
let sync = paramStr(3) == "vsync"
let runs = if paramCount() >= 4: parseInt(paramStr(4)) else: 3
let frames = if paramCount() >= 5: parseInt(paramStr(5)) else: 6
initialize()
let w = setMode(1280,720,"Fig audit",hidden=false)
w.setVsync(sync)
let image = newSurface(4,4)
image.fill(Green)
let texture = w.newTexture(image)
var rects = newSeq[Rect](n)
var positions = newSeq[Point](n)
var group: Group
for i in 0..<n:
  let x = (i*37) mod 1272
  let y = (i*71) mod 712
  rects[i] = rect(x,y,4,4)
  positions[i] = vec2(x,y)
  if mode in ["moving","textured"]:
    let s = newSprite(vec2(x,y),vec2(4,4),Green,texture = (if mode == "textured": texture else: nil))
    s.velocity = vec2((i mod 9)-4,(i mod 7)-3)
    group.add(s)
proc frame() =
  w.fill(Black)
  case mode
  of "rect":
    for r in rects: draw.rectangle(w,Green,r,true)
  of "batch": rectangles(w,Green,rects)
  of "circle":
    for p in positions: draw.circle(w,Green,p,3,true)
  of "line":
    for p in positions: draw.line(w,Green,p,vec2(p.x+4,p.y+3))
  of "mixed":
    for i in 0..<n:
      case i mod 3
      of 0: draw.rectangle(w,Green,rects[i],true)
      of 1: draw.circle(w,Green,positions[i],3,true)
      else: draw.line(w,Green,positions[i],vec2(positions[i].x+4,positions[i].y+3))
  of "textured", "moving":
    if mode == "moving": group.update(1'f32/60)
    group.render(w)
  else: quit("unknown workload")
  w.flip()
frame()
let renderer = w.rendererName()
var glRenderer = "unavailable"
var glVendor = "unavailable"
var glVersion = "unavailable"
if renderer == "opengl":
  let r = glString(0x1F01)
  let v = glString(0x1F00)
  let s = glString(0x1F02)
  if r != nil: glRenderer = $r
  if v != nil: glVendor = $v
  if s != nil: glVersion = $s
let canFinish = renderer == "opengl" and finish() != 0
for j in 0..<2:
  frame()
  if canFinish: discard finish()
var samples = newJArray()
for run in 0..<runs:
  let cpuStart = cpuTime()
  let start = seconds()
  var fs = newJArray()
  for f in 0..<frames:
    let a = seconds()
    frame()
    let b = seconds()
    if canFinish: discard finish()
    let c = seconds()
    fs.add %*{"submission_ms": (b-a)*1000, "completed_ms": (c-a)*1000}
  let elapsed = seconds()-start
  samples.add %*{"frames": fs, "wall_s": elapsed, "cpu_s": cpuTime()-cpuStart}
echo $(%*{"mode": mode, "objects": n, "vsync": sync, "video": videoDriver(),
  "renderer": renderer, "gl_renderer": glRenderer, "gl_vendor": glVendor,
  "gl_version": glVersion, "gl_finish": canFinish, "peak_kib": memory(), "runs": samples})
texture.close()
image.close()
w.close()
shutdown()
