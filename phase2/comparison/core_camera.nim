## show camera with explicit resources

import std/math
import fig

initialize()
let w = setMode(640,480,"camera")
var cameraPosition = vec2(0,0)
var zoom = 1.0'f32
let font = loadFont("src/fig/assets/NotoSans-Regular.ttf",20)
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
    cameraPosition = cameraPosition + vec2(dx,dy).normalized * (150 * dt)
    if input.held(keyQ): zoom = max(0.25'f32,zoom-dt.float32)
    if input.held(keyE): zoom = min(4'f32,zoom+dt.float32)
    let p = (vec2(200,150)-cameraPosition)*zoom
    draw.rectangle(w,Blue,rect(p.x.round.int,p.y.round.int,
      (100*zoom).round.int,(80*zoom).round.int),true)
    w.drawText(font,"Arrows pan, Q/E zoom",White,12,12)
    w.flip()
finally:
  font.close()
  w.close()
  shutdown()
