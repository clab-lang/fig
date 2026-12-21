## Independent Fig compatibility fixture with evolving swimmers.
import std/[random, math, os]
import fig

const
  root = currentSourcePath().parentDir.parentDir
  maxFish = 150
  maxFood = 80
type
  Fish = object
    pos, velocity: Vec2
    energy: float32
    weights: array[4, float32]
  Food = object
    pos: Vec2
    ready: float32

var rng = initRand(42)
var fish: seq[Fish]
var food: array[maxFood, Food]
proc location(): Vec2 = vec2(rng.rand(30..770),rng.rand(40..560))
proc newFish(p: Vec2): Fish =
  result.pos = p
  result.energy = 8
  for w in result.weights.mitems: w = rng.rand(-1.0..1.0).float32

for i in 0..<24: fish.add newFish(location())
for f in food.mitems: f.pos = location()
var paused = false
var camera = initCamera()

game(800,600,"Fig ecosystem compatibility fixture"):
  if pressed(keySpace): paused = not paused
  if pressed(keyEscape): stopGame()
  if clicked(Left):
    for f in food.mitems:
      if f.ready > 0:
        f.pos = mouse.position
        f.ready = 0
        break
  if not paused:
    for f in food.mitems:
      if f.ready > 0:
        f.ready -= dt.float32
        if f.ready <= 0: f.pos = location()
    var babies: seq[Fish]
    for swimmer in fish.mitems:
      var nearest = vec2(0,0)
      var best = float32.high
      for f in food:
        if f.ready <= 0:
          let delta = f.pos-swimmer.pos
          let d = delta.length
          if d < best:
            best = d
            nearest = delta.normalized
      let w = swimmer.weights
      let steer = vec2(tanh(nearest.x*w[0]+nearest.y*w[1]),
                       tanh(nearest.x*w[2]+nearest.y*w[3]))
      swimmer.velocity = steer*75
      swimmer.pos += swimmer.velocity*dt
      if swimmer.pos.x < 0: swimmer.pos.x = 800
      if swimmer.pos.x > 800: swimmer.pos.x = 0
      if swimmer.pos.y < 30: swimmer.pos.y = 590
      if swimmer.pos.y > 600: swimmer.pos.y = 30
      swimmer.energy -= dt.float32*0.7
      let body = rect(swimmer.pos.x.int-9,swimmer.pos.y.int-6,18,12)
      for f in food.mitems:
        if f.ready <= 0 and overlaps(body,rect(f.pos.x.int-4,f.pos.y.int-4,8,8)):
          swimmer.energy += 3
          f.ready = 4
      if swimmer.energy > 13 and fish.len+babies.len < maxFish:
        swimmer.energy *= 0.5
        var baby = swimmer
        for w in baby.weights.mitems: w += rng.rand(-0.15..0.15).float32
        babies.add baby
    var i = fish.high
    while i >= 0:
      if fish[i].energy <= 0: fish.del(i)
      dec i
    fish.add babies
  background rgb(12,35,55)
  for f in food:
    if f.ready <= 0:
      draw(image(root / "examples/simple/assets/checker.png"),f.pos-vec2(4,4),
           scale=1.5,tint=Green,opacity=220)
  for swimmer in fish:
    circle(swimmer.pos,8,Blue)
    line(swimmer.pos,swimmer.pos+swimmer.velocity*0.12,White,2)
    circle(swimmer.pos,8,White,filled=false)
  text("Swimmers " & $fish.len & "   Click to feed | Space pauses",12,8)
