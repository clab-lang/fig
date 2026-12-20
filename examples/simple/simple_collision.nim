## test for overlap during play

import fig

var position = vec2(40, 200)
let obstacle = rect(300, 200, 60, 60)
game(640, 480, "Collision"):
  position += movement(Arrows) * 180 * dt
  let player = rect(position.x.int, position.y.int, 30, 30)
  background Black
  rectangle(obstacle, Blue)
  rectangle(player, if overlaps(player, obstacle): Red else: Green)
