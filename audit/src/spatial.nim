## run the spatial diagnostic for the original performance audit

import std/[os, strutils, times, random, sets, json]
import fig

proc peak(): int =
  result = -1
  when defined(linux):
    for l in lines("/proc/self/status"):
      if l.startsWith("VmHWM:"): return parseInt(l.splitWhitespace()[1])

let n = parseInt(paramStr(1))
let distribution = paramStr(2)
let cell = parseInt(paramStr(3))
let count = if n >= 1_000_000: 8 elif n >= 100_000: 40 else: 200
var rng = initRand(12345)
var group: Group
initialize(headless=true)
for i in 0..<n:
  var x,y: int
  if distribution == "clustered":
    let cluster = i mod 64
    x = (cluster mod 8)*512 + 240 + rng.rand(-24..24)
    y = (cluster div 8)*512 + 240 + rng.rand(-24..24)
  else:
    x = rng.rand(0..4091)
    y = rng.rand(0..4091)
  let s = newSprite(vec2(x,y),vec2(4,4))
  s.velocity = vec2(rng.rand(-2..2),rng.rand(-2..2))
  group.add(s)
var queries: seq[Rect]
for i in 0..<count:
  if distribution == "clustered" and i mod 2 == 0:
    let cluster = i mod 64
    queries.add rect((cluster mod 8)*512+224,(cluster div 8)*512+224,32,32)
  else:
    queries.add rect(rng.rand(0..4064),rng.rand(0..4064),32,32)
var index = initSpatialIndex(cell)
var t = seconds()
index.rebuild(group)
let buildMs = (seconds()-t)*1000
var rebuilds: seq[float64]
for i in 0..<3:
  group.update(1'f32)
  t = seconds()
  index.rebuild(group)
  rebuilds.add (seconds()-t)*1000
t = seconds()
var found = 0
for q in queries: found += index.query(q).len
let queryMs = (seconds()-t)*1000
t = seconds()
var checked = 0
for q in queries:
  let actual = index.query(q)
  var got = initHashSet[pointer]()
  for s in actual: got.incl cast[pointer](s)
  var expected = initHashSet[pointer]()
  for s in group.sprites:
    if overlaps(s.bounds(),q): expected.incl cast[pointer](s)
  doAssert got == expected, "Spatial query differs from brute force"
  inc checked
let bruteAndCheckMs = (seconds()-t)*1000
t = seconds()
var bruteCount = 0
for q in queries:
  for s in group.sprites:
    if overlaps(s.bounds(),q): inc bruteCount
let bruteMs = (seconds()-t)*1000
doAssert found == bruteCount
echo $(%*{"n":n,"distribution":distribution,"cell":cell,"queries":count,
  "build_ms":buildMs,"rebuild_ms":rebuilds,"query_total_ms":queryMs,
  "query_us":queryMs*1000/count.float,"queries_per_s":count.float/(queryMs/1000),
  "brute_ms":bruteMs,"validation_ms":bruteAndCheckMs,"validated":checked,
  "matches":found,"peak_kib":peak()})
index = default(SpatialIndex)
group = default(Group)
shutdown()
