## show window with explicit resources

import fig

initialize()
let w = setMode(640,480,"window")
try:
  var input: Input
  var event: Event
  var clock = initClock(60)
  while not input.quitRequested:
    let dt = clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    w.fill(Black)
    w.flip()
finally:
  w.close()
  shutdown()
