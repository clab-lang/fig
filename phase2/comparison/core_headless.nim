## show headless with explicit resources

import fig

initialize(headless=true)
try:
  var distance = 0.0
  let step = initFixedStep(60)
  for tick in 0..<10000:
    distance += 10 * step.step
  echo "Distance after 10,000 ticks: ", distance
finally:
  shutdown()
