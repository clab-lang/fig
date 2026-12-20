## run the compare diagnostic for the original performance audit

import std/[os,strutils,times,json]
import fig
proc mem(): int =
  result = -1
  when defined(linux):
    for l in lines("/proc/self/status"):
      if l.startsWith("VmRSS:"): return parseInt(l.splitWhitespace()[1])
proc peak(): int =
  result = -1
  when defined(linux):
    for l in lines("/proc/self/status"):
      if l.startsWith("VmHWM:"): return parseInt(l.splitWhitespace()[1])
let mode = paramStr(1)
let n = parseInt(paramStr(2))
let before = mem()
initialize(headless=mode != "window")
var checksum = 0.0
var surfaceImage, tile: Surface
var window: Window
var rects = newSeq[Rect](n)
var points, velocities = newSeq[Vec2](n)
var spritesGroup: Group
for i in 0..<n:
  let x = ((i div 2)*17) mod 1272 + i mod 2
  let y = ((i div 2)*31) mod 712
  rects[i] = rect(x,y,4,4)
  points[i] = vec2(x,y)
  velocities[i] = vec2((i mod 5)-2,(i mod 7)-3)
if mode in ["rect","circle","sprite","pixels"]:
  surfaceImage = newSurface(1280,720)
  tile = newSurface(4,4)
  tile.fill(Green)
if mode == "memory":
  for i in 0..<n:
    let s = newSprite(points[i],vec2(4,4),Green)
    s.velocity = velocities[i]
    spritesGroup.add(s)
let allocated = mem()
proc frame() =
  case mode
  of "window":
    let w = setMode(1280,720,"comparison",hidden=true)
    w.close()
  of "rect":
    surfaceImage.fill(Black)
    for r in rects: draw.rectangle(surfaceImage,Green,r,true)
  of "circle":
    surfaceImage.fill(Black)
    for p in points: draw.circle(surfaceImage,Green,p,3,true)
  of "sprite":
    surfaceImage.fill(Black)
    for r in rects: tile.blit(surfaceImage,r.x.int,r.y.int)
  of "pixels":
    surfaceImage.fill(Black)
    withPixels(surfaceImage,p):
      for i in 0..<n: p[i mod 1280,(i div 1280) mod 720] = Green
  of "vector":
    var sum = 0.0
    for i in 0..<n: sum += points[i].dot(velocities[i]).float64
    checksum += sum
  of "collision":
    var hits = 0
    for i in 0..<n:
      if overlaps(rects[i],rects[i xor 1]): inc hits
    checksum += hits.float64
  of "moving":
    var hits = 0
    for i in 0..<n:
      points[i] = points[i]+velocities[i]
      if points[i].x < 0: points[i].x = 1280
      if points[i].x > 1280: points[i].x = 0
      if points[i].y < 0: points[i].y = 720
      if points[i].y > 720: points[i].y = 0
    for i in 0..<n:
      let d = points[i]-points[i xor 1]
      if d.dot(d) <= 16: inc hits
    checksum += hits.float64
  of "memory": discard
  else: quit("unknown mode")
for i in 0..<2: frame()
var samples = newJArray()
for run in 0..<5:
  let start = seconds()
  let cpu = cpuTime()
  for i in 0..<3: frame()
  samples.add %*{"ms_per_frame":(seconds()-start)*1000/3,"cpu_ms_per_frame":(cpuTime()-cpu)*1000/3}
echo $(%*{"implementation":"fig","mode":mode,"n":n,"samples":samples,
  "rss_before_kib":before,"rss_allocated_kib":allocated,"peak_kib":peak(),
  "checksum":checksum})
if tile != nil: tile.close()
if surfaceImage != nil: surfaceImage.close()
spritesGroup = default(Group)
shutdown()
