## show fixed with explicit resources

import fig

initialize()
let w = setMode(640,480,"fixed")
var simulation = initFixedStep(60)
var position = vec2(20,200)
try:
  var input: Input
  var event: Event
  var clock = initClock(60)
  while not input.quitRequested:
    let dt = clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    w.fill(Black)
    for step in 0..<simulation.advance(dt):
      position.x += 100 * simulation.step.float32
      if position.x >= 640: position.x = 0
    draw.circle(w,Green,position,12,true)
    w.flip()
finally:
  w.close()
  shutdown()
