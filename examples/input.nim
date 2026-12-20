## turn window events into input state

import fig
import support
initialize()
let w = setMode(640,480,"Fig input")
try:
  var i: Input
  var e: Event
  let budget = frameBudget()
  var frames = 0
  w.startTextInput()
  while not i.quitRequested and (budget == 0 or frames < budget):
    i.beginFrame()
    while pollEvent(e):
      i.update(e)
      if e.kind in {textInput, mouseWheel, windowResize, gamepadAdded}: echo e
    if i.pressed(keyEscape): break
    w.fill(Black)
    w.flip()
    inc frames
  w.stopTextInput()
finally:
  w.close()
  shutdown()
