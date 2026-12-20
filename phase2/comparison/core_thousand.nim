## show thousand with explicit resources

import fig

initialize()
let w = setMode(640,480,"thousand")
var elapsed = 0.0
var boxes = newSeq[Rect](1000)
try:
  var input: Input
  var event: Event
  var clock = initClock(60)
  while not input.quitRequested:
    let dt = clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    w.fill(Black)
    elapsed += dt
    for i in 0..<boxes.len:
      boxes[i] = rect((i*37+(elapsed*60).int) mod 636,(i*71) mod 476,4,4)
    rectangles(w,Green,boxes)
    w.flip()
finally:
  w.close()
  shutdown()
