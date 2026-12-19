## Run once per process with an object count argument.
import std/[os, strutils]
import fig
proc rssKiB(): int =
  when defined(linux):
    for line in lines("/proc/self/status"):
      if line.startsWith("VmRSS:"): return parseInt(line.splitWhitespace()[1])
  -1
let n = if paramCount() > 0: parseInt(paramStr(1)) else: 10000
initialize(headless=true)
let before = rssKiB()
var g: Group
let start = seconds()
for i in 0..<n:
  g.add newSprite(vec2(i mod 1000,i div 1000),vec2(2,2),Green)
let elapsed = (seconds()-start)*1000
echo "objects,create_ms,rss_before_kib,rss_after_kib,delta_kib"
let after = rssKiB()
echo n,",",formatFloat(elapsed,ffDecimal,3),",",before,",",after,",",after-before
g = default(Group)
shutdown()
