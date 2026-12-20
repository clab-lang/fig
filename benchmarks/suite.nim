## run with -d:release. rendering includes presentation and uses the selected SDL driver.
import std/[algorithm, strutils, os]
import fig

proc rssKiB(): int =
  when defined(linux):
    try:
      for line in lines("/proc/self/status"):
        if line.startsWith("VmRSS:"):
          return parseInt(line.splitWhitespace()[1])
    except OSError: discard
  -1

proc measure(name: string,n: int,body: proc(): int) =
  discard body()
  var samples: array[3,float64]
  var checksum = 0
  for i in 0..<samples.len:
    let start = seconds()
    checksum = body()
    samples[i] = (seconds()-start)*1000
  samples.sort()
  echo name,",",n,",",formatFloat(samples[1],ffDecimal,6),",",checksum,",",rssKiB()

initialize()
let w = setMode(640,480,"Fig benchmark",hidden=true)
w.setVsync(false)
let image = newSurface(4,4)
image.fill(Green)
let texture = w.newTexture(image)
let eventType = newEventType()
echo "workload,objects,median_ms,checksum,rss_kib"
for n in [100,1000,10000,100000]:
  let positions = block:
    var p = newSeq[Rect](n)
    for i in 0..<n: p[i] = rect(((i div 2)*17) mod 634 + i mod 2,((i div 2)*31) mod 476,4,4)
    p
  var group: Group
  for i in 0..<n:
    group.add newSprite(vec2(positions[i].x,positions[i].y),vec2(4,4),Green)
  measure("primitive_rect",n,proc(): int =
    w.fill(Black)
    for r in positions: rectangle(w,Green,r,true)
    w.flip()
    n)
  measure("primitive_batch",n,proc(): int =
    w.fill(Black)
    rectangles(w,Green,positions)
    w.flip()
    n)
  measure("sprite_render",n,proc(): int =
    w.fill(Black)
    group.render(w)
    w.flip()
    group.len)
  measure("texture_blit",n,proc(): int =
    w.fill(Black)
    for r in positions: texture.blit(r.x,r.y,r.w,r.h)
    w.flip()
    n)
  let pixels = newSurface(256,256)
  measure("pixel_write",n,proc(): int =
    withPixels(pixels,p):
      for i in 0..<n: p[i mod 256,(i div 256) mod 256] = Red
    n)
  measure("collision_pairs",n,proc(): int =
    var hits = 0
    for i in 0..<n:
      if overlaps(positions[i],positions[i xor 1]): inc hits
    hits)
  measure("event_roundtrip",n,proc(): int =
    var e: Event
    var count = 0
    for i in 0..<n:
      post(eventType,i)
      while pollEvent(e):
        if e.kind == custom: inc count
    count)
  measure("event_batch_256",n,proc(): int =
    var e: Event
    var count = 0
    var sent = 0
    while sent < n:
      let batch = min(256,n-sent)
      for j in 0..<batch: post(eventType,sent+j)
      while pollEvent(e):
        if e.kind == custom: inc count
      sent += batch
    count)
  pixels.close()
for n in [100,1000,10000]:
  measure("surface_create_close",n,proc(): int =
    for i in 0..<n:
      let s = newSurface(8,8)
      s.close()
    n)
for n in [100,1000]:
  measure("texture_create_close",n,proc(): int =
    for i in 0..<n:
      let t = w.newTexture(image)
      t.close()
    n)
texture.close()
image.close()
w.close()
shutdown()
