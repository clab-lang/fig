## move and draw a group of sprites

import fig
import support
initialize()
let w = setMode(640,480,"Fig dodge")
try:
  var clock = initClock(60)
  var fixed = initFixedStep(60)
  var group: Group
  let player = newSprite(vec2(300,410),vec2(32,32),Green,1)
  group.add(player)
  for n in 0..<8:
    let enemy = newSprite(vec2(35+n*75,30+(n mod 3)*55),vec2(25,25),Red)
    enemy.velocity = vec2(0,50+n*8)
    group.add(enemy)
  var i: Input
  var e: Event
  let budget = frameBudget()
  var frames = 0
  while not i.quitRequested and (budget == 0 or frames < budget):
    let dt = clock.tick()
    i.beginFrame()
    while pollEvent(e): i.update(e)
    if i.pressed(keyEscape): break
    player.velocity = vec2((if i.held(keyRight) or i.held(keyD): 220 else: 0) -
      (if i.held(keyLeft) or i.held(keyA): 220 else: 0),0)
    for step in 0..<fixed.advance(dt):
      group.update(fixed.step.float32)
      player.position.x = clamp(player.position.x,0,608)
      for s in group.sprites:
        if s != player:
          if s.position.y > 480: s.position.y = -25
          if s.collides(player): player.position.x = 300
    w.fill(Black)
    group.render(w)
    w.flip()
    inc frames
finally:
  w.close()
  shutdown()
