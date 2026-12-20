## reverse motion at window edges

import std/random
import fig
import support
type Ball = object
  pos, velocity: Vec2
initialize()
let w = setMode(640,480,"Fig bouncing balls")
try:
  var rng = initRand(42)
  var balls: array[40,Ball]
  for b in balls.mitems:
    b.pos = vec2(rng.rand(20..620),rng.rand(20..460))
    b.velocity = vec2(rng.rand(-180..180),rng.rand(-180..180))
  var clock = initClock(60)
  var fixed = initFixedStep(120)
  var i: Input
  var e: Event
  let budget = frameBudget()
  var frames = 0
  while not i.quitRequested and (budget == 0 or frames < budget):
    let dt = clock.tick()
    i.beginFrame()
    while pollEvent(e): i.update(e)
    if i.pressed(keyEscape): break
    for step in 0..<fixed.advance(dt):
      for b in balls.mitems:
        b.pos = b.pos+b.velocity*fixed.step.float32
        if b.pos.x < 10 or b.pos.x > 630:
          b.pos.x = clamp(b.pos.x,10,630)
          b.velocity.x = -b.velocity.x
        if b.pos.y < 10 or b.pos.y > 470:
          b.pos.y = clamp(b.pos.y,10,470)
          b.velocity.y = -b.velocity.y
    w.fill(Black)
    for b in balls: draw.circle(w,Green,b.pos,10,true)
    w.flip()
    inc frames
finally:
  w.close()
  shutdown()
