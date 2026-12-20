## show text with explicit resources

import fig

initialize()
let w = setMode(640,480,"text")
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
    w.drawText(font,"Hello, Fig!",White,320,220,center)
    w.flip()
finally:
  font.close()
  w.close()
  shutdown()
