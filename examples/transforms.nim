## change an image before drawing it

import fig
import support
initialize()
let w = setMode(640,480,"Fig transformations")
let source = newSurface(80,60)
source.fill(Blue)
draw.circle(source,Green,vec2(40,30),20,true)
try:
  var i: Input
  var e: Event
  let budget = frameBudget()
  var frames = 0
  while not i.quitRequested and (budget == 0 or frames < budget):
    i.beginFrame()
    while pollEvent(e): i.update(e)
    if i.pressed(keyEscape): break
    let rotatedImage = source.rotated((frames mod 360).float)
    let texture = w.newTexture(rotatedImage)
    w.fill(Black)
    texture.blit(220,140,200,200)
    w.flip()
    texture.close()
    rotatedImage.close()
    inc frames
finally:
  source.close()
  w.close()
  shutdown()
