## run a window until quit

import fig
initialize()
let w = setMode(800, 600, "Hello, Fig!")
try:
  var input: Input
  var e: Event
  var clock = initClock(60)
  while not input.quitRequested:
    discard clock.tick()
    input.beginFrame()
    while pollEvent(e): input.update(e)
    if input.pressed(keyEscape): break
    w.fill(Black)
    draw.circle(w, Green, vec2(400, 300), 30, true)
    w.flip()
finally:
  w.close()
  shutdown()
