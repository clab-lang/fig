## show movement with explicit resources

import fig

initialize()
let w = setMode(640,480,"movement")
var position = vec2(320,240)
try:
  var input: Input
  var event: Event
  var clock = initClock(60)
  while not input.quitRequested:
    let dt = clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    w.fill(Black)
    let dx = ord(input.held(keyD))-ord(input.held(keyA))
    let dy = ord(input.held(keyS))-ord(input.held(keyW))
    position = position + vec2(dx,dy).normalized * (200 * dt)
    draw.circle(w, Green, position, 20, true)
    w.flip()
finally:
  w.close()
  shutdown()
