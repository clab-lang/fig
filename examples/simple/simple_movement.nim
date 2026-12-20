## turn held keys into movement

import fig

var position = vec2(320, 240)
game(640, 480, "WASD movement"):
  position += movement(WASD) * 200 * dt
  background Black
  circle(position, 20, Green)
