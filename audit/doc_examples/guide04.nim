## collect text and key events

import fig
initialize()
let w = setMode(500, 300, "Input demo")
var input: Input
var e: Event
var clock = initClock(60)
w.startTextInput()
for frame in 0..<180:
  discard clock.tick()
  input.beginFrame()
  while pollEvent(e):
    input.update(e)
    if e.kind == textInput: echo e.text
  if input.quitRequested: break
  if input.pressed(keySpace): echo "Space pressed"
  if input.mousePressed(1): echo "Left click"
  w.fill(if input.held(keyA): Green else: Black)
  w.flip()
w.stopTextInput()
w.close()
shutdown()
