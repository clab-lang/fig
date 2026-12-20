## show image with explicit resources

import fig

initialize()
let w = setMode(640,480,"image")
let surface = loadImage("examples/simple/assets/checker.png")
let texture = w.newTexture(surface)
surface.close()
try:
  var input: Input
  var event: Event
  var clock = initClock(60)
  while not input.quitRequested:
    let dt = clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    w.fill(Black)
    texture.blit(100,100,96,96)
    w.flip()
finally:
  texture.close()
  w.close()
  shutdown()
