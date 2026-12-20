## run simulation steps without opening a window

import fig

var distance = 0.0
simulate(hz=60, steps=10000):
  distance += 10 * dt
echo "Distance after 10,000 ticks: ", distance
