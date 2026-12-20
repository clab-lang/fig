## draw a thousand objects in one frame

import fig

var elapsed = 0.0
var boxes = newSeq[Rect](1000)
game(640, 480, "1,000 moving objects"):
  elapsed += dt
  for i in 0..<boxes.len:
    boxes[i] = rect((i*37 + (elapsed*60).int) mod 636, (i*71) mod 476, 4, 4)
  background Black
  batchRectangles(boxes, Green)
