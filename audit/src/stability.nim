## run the stability diagnostic for the original performance audit

import std/[os, strutils, math, times]
import fig

proc memory(): tuple[rss,peak: int] =
  result = (-1,-1)
  when defined(linux):
    for line in lines("/proc/self/status"):
      if line.startsWith("VmRSS:"): result.rss = parseInt(line.splitWhitespace()[1])
      if line.startsWith("VmHWM:"): result.peak = parseInt(line.splitWhitespace()[1])

let duration = if paramCount() > 0: parseFloat(paramStr(1)) else: 900.0
initialize(headless=true)
var group: Group
for i in 0..<1000:
  let s = newSprite(vec2((i*37) mod 1280,(i*71) mod 720),vec2(4,4))
  s.velocity = vec2((i mod 21)-10,(i mod 17)-8)
  group.add(s)
var index = initSpatialIndex(32)
var clock = initClock(60)
let start = seconds()
var sample = start
var cpuStart = cpuTime()
var ticks = 0
var sampleTicks = 0
var sumTickMs = 0.0
var checksum = 0
echo "elapsed_s,ticks,interval_tps,mean_work_ms,rss_kib,peak_kib,cpu_percent,checksum"
stdout.flushFile()
while seconds()-start < duration:
  let work = seconds()
  group.update(1'f32/60)
  for s in group.sprites:
    if s.position.x < 0: s.position.x = 1279
    if s.position.x >= 1280: s.position.x = 0
    if s.position.y < 0: s.position.y = 719
    if s.position.y >= 720: s.position.y = 0
  index.rebuild(group)
  for i in 0..<16:
    checksum += index.query(rect((ticks*7+i*71) mod 1280,(ticks*3+i*43) mod 720,24,24)).len
  if ticks mod 60 == 0:
    let s = newSurface(32,32)
    s.fill(Green)
    s.close()
  sumTickMs += (seconds()-work)*1000
  inc ticks
  inc sampleTicks
  discard clock.tick()
  let now = seconds()
  if now-sample >= 10 or now-start >= duration:
    let mem = memory()
    let cpuNow = cpuTime()
    echo formatFloat(now-start,ffDecimal,3),",",ticks,",",
      formatFloat(sampleTicks.float/(now-sample),ffDecimal,3),",",
      formatFloat(sumTickMs/sampleTicks.float,ffDecimal,3),",",mem.rss,",",mem.peak,",",
      formatFloat(100*(cpuNow-cpuStart)/(now-sample),ffDecimal,2),",",checksum
    stdout.flushFile()
    sample = now
    cpuStart = cpuNow
    sampleTicks = 0
    sumTickMs = 0
group = default(Group)
shutdown()
