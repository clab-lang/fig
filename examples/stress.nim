## put repeated drawing under load

import std/[math, os, strutils]
import fig
import support
type Mover = object
  pos, velocity: Vec2
initialize()
let w = setMode(640,480,"Fig moving objects")
try:
  var count = 10000
  for arg in commandLineParams():
    if arg.startsWith("--objects:"): count = parseInt(arg[10..^1])
  if count <= 0: raise newException(ValueError,"Object count must be positive")
  var movers = newSeq[Mover](count)
  var rects = newSeq[Rect](count)
  for n in 0..<count:
    movers[n] = Mover(pos:vec2((n*17) mod 640,(n*31) mod 480),
      velocity:vec2((n mod 100)-50,(n mod 80)-40))
  var clock = initClock(60)
  var fixed = initFixedStep(60)
  var i: Input
  var e: Event
  let budget = frameBudget()
  var frames = 0
  var camera = vec2(0,0)
  while not i.quitRequested and (budget == 0 or frames < budget):
    let dt = clock.tick()
    i.beginFrame()
    while pollEvent(e): i.update(e)
    if i.pressed(keyEscape): break
    if i.held(keyA): camera.x -= (100*dt).float32
    if i.held(keyD): camera.x += (100*dt).float32
    for step in 0..<fixed.advance(dt):
      for m in movers.mitems:
        m.pos = m.pos+m.velocity*fixed.step.float32
        if m.pos.x < 0 or m.pos.x >= 640: m.velocity.x = -m.velocity.x
        if m.pos.y < 0 or m.pos.y >= 480: m.velocity.y = -m.velocity.y
        m.pos.x = clamp(m.pos.x,0,639)
        m.pos.y = clamp(m.pos.y,0,479)
    for n in 0..<count:
      let p = movers[n].pos-camera
      rects[n] = rect(p.x.int,p.y.int,2,2)
    w.fill(Black)
    rectangles(w,Green,rects)
    w.flip()
    inc frames
  echo "Rendered ",frames," frames with ",count," objects"
finally:
  w.close()
  shutdown()
