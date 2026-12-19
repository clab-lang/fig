## CPU-only comparison with pygame_rects.py. No presentation or VSync.
import std/[algorithm, strutils]
import fig
initialize(headless=true)
let s = newSurface(640,480)
echo "implementation,objects,median_ms,checksum"
for n in [100,1000,10000,100000]:
  var positions = newSeq[Rect](n)
  for i in 0..<n:
    positions[i] = rect(((i div 2)*17) mod 634 + i mod 2,((i div 2)*31) mod 476,4,4)
  var samples: array[5,float64]
  for run in -1..<5:
    let start = seconds()
    s.fill(Black)
    for r in positions: rectangle(s,Green,r,true)
    let elapsed = (seconds()-start)*1000
    if run >= 0: samples[run] = elapsed
  samples.sort()
  echo "fig,",n,",",formatFloat(samples[2],ffDecimal,6),",",s.pixel(0,0).g
s.close()
shutdown()
