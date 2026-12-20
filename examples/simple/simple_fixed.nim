## use a fixed tick rate even when frame times vary

import fig

var simulation = initSimulation(60)
var position = vec2(20, 200)
game(640, 480, "Fixed timestep"):
  for step in 0..<simulation.advance(dt):
    position.x += 100 * simulation.dt.float32
    if position.x >= 640: position.x = 0
  background Black
  circle(position, 12, Green)
