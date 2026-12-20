## show collision with explicit resources

import fig

initialize()
let w = setMode(640,480,"collision")
var position = vec2(40,200)
let obstacle = rect(300,200,60,60)
try:
  var input: Input
  var event: Event
  var clock = initClock(60)
  while not input.quitRequested:
    let dt = clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    w.fill(Black)
    let dx = ord(input.held(keyRight))-ord(input.held(keyLeft))
    let dy = ord(input.held(keyDownArrow))-ord(input.held(keyUpArrow))
    position = position + vec2(dx,dy).normalized * (180 * dt)
    let player = rect(position.x.int,position.y.int,30,30)
    draw.rectangle(w,Blue,obstacle,true)
    draw.rectangle(w,(if overlaps(player,obstacle): Red else: Green),player,true)
    w.flip()
finally:
  w.close()
  shutdown()
