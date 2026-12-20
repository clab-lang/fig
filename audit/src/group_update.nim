## run the group update diagnostic for the original performance audit

import std/[os,strutils,json,times]
import fig
let n = parseInt(paramStr(1))
initialize(headless=true)
var group: Group
for i in 0..<n:
  let s = newSprite(vec2(i mod 1280,i mod 720),vec2(4,4))
  s.velocity = vec2(1,2)
  group.add(s)
for i in 0..<3: group.update(1'f32/60)
let start = seconds()
let cpu = cpuTime()
for i in 0..<20: group.update(1'f32/60)
echo $(%*{"n":n,"iterations":20,"wall_ms":(seconds()-start)*1000,
  "cpu_ms":(cpuTime()-cpu)*1000,"count":group.len})
group = default(Group)
shutdown()
