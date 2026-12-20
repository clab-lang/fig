## update many moving points each frame

import std/[random, math]
import fig
import support
type Particle = object
  pos, velocity: Vec2
  life: float32
initialize()
let w = setMode(640,480,"Fig particles")
try:
  var rng = initRand(7)
  var particles: array[1000,Particle]
  var clock = initClock(60)
  var i: Input
  var e: Event
  let budget = frameBudget()
  var frames = 0
  while not i.quitRequested and (budget == 0 or frames < budget):
    let dt = min(clock.tick(),0.05).float32
    i.beginFrame()
    while pollEvent(e): i.update(e)
    if i.pressed(keyEscape): break
    w.fill(Black)
    for p in particles.mitems:
      if p.life <= 0:
        let angle = rng.rand(2*PI)
        let speed = rng.rand(30.0..180.0)
        p.pos = vec2(320,300)
        p.velocity = vec2(cos(angle)*speed,sin(angle)*speed-100)
        p.life = rng.rand(0.3..1.5).float32
      p.life -= dt
      p.velocity.y += 100*dt
      p.pos = p.pos+p.velocity*dt
      draw.rectangle(w,Green,rect(p.pos.x.int,p.pos.y.int,2,2),true)
    w.flip()
    inc frames
finally:
  w.close()
  shutdown()
