## control sound playback

import fig
import support
initialize()
let w = setMode(640,480,"Fig audio playground")
let low = tone(220,0.3)
let high = tone(440,0.3)
var mixer = initMixer(8)
try:
  var clock = initClock(60)
  var i: Input
  var e: Event
  let budget = frameBudget()
  var frames = 0
  while not i.quitRequested and (budget == 0 or frames < budget):
    discard clock.tick()
    i.beginFrame()
    while pollEvent(e): i.update(e)
    if i.pressed(keyEscape): break
    if i.pressed(keyA): discard mixer.play(low)
    if i.pressed(keyD) or frames == 0: discard mixer.play(high)
    mixer.update()
    w.fill(Black)
    draw.circle(w,(if i.held(keyA): Green else: Blue),vec2(320,240),60,true)
    w.flip()
    inc frames
finally:
  mixer.close()
  low.close()
  high.close()
  w.close()
  shutdown()
