## run the simulation diagnostic for the original performance audit

import std/[os, strutils, times, random, math, json]
import fig
const glHeader = currentSourcePath().parentDir / "glinfo.h"
proc finish(): cint {.importc:"audit_gl_finish",header:glHeader.}
proc peak(): int =
  result = -1
  when defined(linux):
    for l in lines("/proc/self/status"):
      if l.startsWith("VmHWM:"): return parseInt(l.splitWhitespace()[1])
let n = parseInt(paramStr(1))
let rendered = paramStr(2) == "rendered"
let ticks = if paramCount() >= 3: parseInt(paramStr(3)) else: 8
initialize(headless=not rendered)
var window: Window
if rendered:
  window = setMode(1280,720,"Fig simulation audit")
  window.setVsync(false)
var rng = initRand(8128)
var group: Group
var energy = newSeq[float32](n)
var velocities = newSeq[Vec2](n)
for i in 0..<n:
  let s = newSprite(vec2(rng.rand(0..4091),rng.rand(0..4091)),vec2(4,4),Green)
  s.velocity = vec2(rng.rand(-4..4),rng.rand(-4..4))
  energy[i] = 100
  group.add(s)
var index = initSpatialIndex(32)
var drawRects = newSeq[Rect](if rendered: n else: 0)
var records = newJArray()
var checksum = 0'u64
for tick in 0..<(ticks+2):
  let start = seconds()
  index.rebuild(group)
  let built = seconds()
  var i = 0
  var collisions = 0
  for s in group.sprites:
    let p = s.position
    let nearby = index.query(rect(p.x.int-8,p.y.int-8,20,20))
    var steer = vec2(0,0)
    for other in nearby:
      if other != s:
        if s.collides(other): inc collisions
        let delta = p-other.position
        steer = steer+delta
    let jitter = vec2(((i+tick*3) mod 7)-3,((i*3+tick) mod 7)-3)
    velocities[i] = (s.velocity*0.9'f32 + steer.normalized*0.2'f32 + jitter*0.05'f32)
    energy[i] = max(0'f32,energy[i]-0.01'f32+min(0.005'f32,nearby.len.float32*0.0001'f32))
    inc i
  let queried = seconds()
  i = 0
  for s in group.sprites:
    s.velocity = velocities[i]
    s.position = s.position+s.velocity*(1'f32/60)
    if s.position.x < 0: s.position.x = 4091
    if s.position.x > 4091: s.position.x = 0
    if s.position.y < 0: s.position.y = 4091
    if s.position.y > 4091: s.position.y = 0
    checksum = (checksum xor uint64(cast[uint32](s.position.x))) * 1099511628211'u64
    checksum = (checksum xor uint64(cast[uint32](energy[i]))) * 1099511628211'u64
    if rendered:
      drawRects[i] = rect((s.position.x*1280/4096).int,(s.position.y*720/4096).int,2,2)
    inc i
  if rendered:
    window.fill(Black)
    rectangles(window,Green,drawRects)
    window.flip()
    if window.rendererName() == "opengl": discard finish()
  let done = seconds()
  if tick >= 2:
    records.add %*{"tick_ms":(done-start)*1000,"build_ms":(built-start)*1000,
      "query_decide_ms":(queried-built)*1000,"collisions":collisions}
echo $(%*{"n":n,"rendered":rendered,"ticks":ticks,"seed":8128,
  "checksum": $checksum,"peak_kib":peak(),"samples":records})
index = default(SpatialIndex)
group = default(Group)
if rendered: window.close()
shutdown()
