## respond to key changes during play

import fig
import support
initialize()
let w = setMode(640,480,"Fig keyboard")
try:
  var pos = vec2(300,220)
  var clock = initClock(60)
  var i: Input
  var e: Event
  let budget = frameBudget()
  var frames = 0
  while not i.quitRequested and (budget == 0 or frames < budget):
    let dt = min(clock.tick(),0.1).float32
    i.beginFrame()
    while pollEvent(e): i.update(e)
    if i.pressed(keyEscape): break
    let x = ord(i.held(keyRight) or i.held(keyD)) - ord(i.held(keyLeft) or i.held(keyA))
    let y = ord(i.held(keyUpArrow) or i.held(keyW)) - ord(i.held(keyDownArrow) or i.held(keyS))
    pos = pos+vec2(x,-y).normalized*(200*dt)
    pos.x = clamp(pos.x,0,608)
    pos.y = clamp(pos.y,0,448)
    w.fill(Black)
    draw.rectangle(w,Green,rect(pos.x.int,pos.y.int,32,32),true)
    w.flip()
    inc frames
finally:
  w.close()
  shutdown()
