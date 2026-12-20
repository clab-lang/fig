## show how to render letters from a font

import std/[os, unicode]
import fig
import support
initialize()
let w = setMode(640,480,"Fig text")
let font = loadFont(currentSourcePath().parentDir / "assets/NotoSans-Regular.ttf",32)
try:
  w.startTextInput()
  var clock = initClock(60)
  var i: Input
  var e: Event
  var text = "Type here"
  let budget = frameBudget()
  var frames = 0
  while not i.quitRequested and (budget == 0 or frames < budget):
    discard clock.tick()
    i.beginFrame()
    while pollEvent(e):
      i.update(e)
      if e.kind == textInput: text.add e.text
    if i.pressed(keyBackspace) and text.runeLen > 0:
      text = text.runeSubStr(0,text.runeLen-1)
    if i.pressed(keyEscape): break
    w.fill(Black)
    w.drawText(font,text,White,320,200,center)
    w.flip()
    inc frames
  w.stopTextInput()
finally:
  font.close()
  w.close()
  shutdown()
