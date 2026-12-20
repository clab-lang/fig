## time controls and graphs without presenting the frame

import std/[strutils, os, math]
import fig
import fig/ui

let count = if paramCount() > 0: parseInt(paramStr(1)) else: 100
let graphSize = if paramCount() > 1: parseInt(paramStr(2)) else: 0
var controls = initUi()
var values = newSeq[float](graphSize)
for i in 0..<values.len: values[i] = sin(i.float*0.01)
var frame = 0
var elapsed = 0.0
gameWithFps(640,480,"UI benchmark",0):
  let start = seconds()
  background Black
  uiFrame(controls,window,input):
    if graphSize > 0:
      at(rect(0,0,640,120))
      plot("Series",values)
    else:
      for i in 0..<count:
        at(rect((i mod 10)*64,((i div 10) mod 16)*30,62,28))
        discard button("Button")
  elapsed += seconds()-start
  inc frame
  if frame == 5: stopGame()
echo count, ",", graphSize, ",", elapsed/5
