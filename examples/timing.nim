## measure elapsed time between frames

import fig
initialize(headless=true)
try:
  var clock = initClock(60)
  var fixed = initFixedStep(60)
  var timers: Timers
  discard timers.schedule(0.05,true)
  for frame in 0..<5:
    let dt = clock.tick()
    echo "steps=", fixed.advance(dt), " timers=", timers.advance(dt)
finally:
  shutdown()
