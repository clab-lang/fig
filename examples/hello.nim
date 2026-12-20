## present a frame in a window

import fig
import support
initialize()
let screen = setMode(800,600,"Hello, Fig!")
try:
  let budget = frameBudget()
  var frames = 0
  var input: Input
  var event: Event
  while not input.quitRequested and (budget == 0 or frames < budget):
    input.beginFrame()
    while pollEvent(event): input.update(event)
    if input.pressed(keyEscape): break
    screen.fill(Black)
    screen.flip()
    inc frames
finally:
  screen.close()
  shutdown()
