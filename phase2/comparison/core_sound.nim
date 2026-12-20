## show sound with explicit resources

import fig

initialize()
let w = setMode(640,480,"sound")
let sound = loadSound("examples/simple/assets/tone.wav")
var voice: Voice
var played = false
try:
  var input: Input
  var event: Event
  var clock = initClock(60)
  while not input.quitRequested:
    let dt = clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    w.fill(Black)
    if not played:
      voice = sound.play(volume=0.3)
      played = true
    w.flip()
finally:
  if voice != nil: voice.close()
  sound.close()
  w.close()
  shutdown()
