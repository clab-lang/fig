## combine timers and fixed steps

import fig
initialize(headless = true)
var fixed = initFixedStep(60)
var timers: Timers
let alarm = timers.schedule(0.5)
let pulse = timers.schedule(0.25, repeat = true)
var steps = 0
for frame in 0..<60:
  let dt = 1.0 / 60.0
  steps += fixed.advance(dt)
  for id in timers.advance(dt):
    if id == alarm: echo "Alarm"
    if id == pulse: echo "Pulse"
timers.cancel(pulse)
echo "Steps: ", steps
shutdown()
