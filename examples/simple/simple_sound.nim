## play a cached sound

import std/os
import fig

const path = currentSourcePath().parentDir / "assets/tone.wav"
var played = false
game(640, 480, "Sound"):
  if not played:
    play(sound(path), volume=0.3)
    played = true
  background Black
