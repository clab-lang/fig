## combine drawing primitives on one canvas

import fig
import support
initialize()
let w = setMode(640,480,"Fig drawing")
try:
  var i: Input
  var e: Event
  let budget = frameBudget()
  var frames = 0
  while not i.quitRequested and (budget == 0 or frames < budget):
    i.beginFrame()
    while pollEvent(e): i.update(e)
    if i.pressed(keyEscape): break
    w.fill(Black)
    draw.circle(w,Green,vec2(120,120),55,true)
    draw.rectangle(w,Blue,rect(220,65,110,110),thickness=4)
    draw.roundedRectangle(w,Red,rect(390,65,150,110),20,true)
    draw.ellipse(w,White,vec2(150,320),80,35,true)
    draw.polygon(w,Green,[vec2(300,380),vec2(380,240),vec2(460,380)])
    draw.line(w,White,vec2(20,220),vec2(600,220),3)
    w.flip()
    inc frames
finally:
  w.close()
  shutdown()
