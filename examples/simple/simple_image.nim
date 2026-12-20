## reuse a loaded image across frames

import std/os
import fig

const path = currentSourcePath().parentDir / "assets/checker.png"
game(640, 480, "Image"):
  let player = image(path)
  background Black
  draw(player, vec2(100, 100), scale=3)
