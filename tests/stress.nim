## check resource stress

import std/unittest
import fig
initialize()
suite "resource stress":
  test "repeated windows and textures":
    for i in 0..<100:
      let w = setMode(32,32,"stress",hidden=true)
      let s = newSurface(4,4)
      for j in 0..<10:
        let t = w.newTexture(s)
        t.blit(0,0,4,4)
        t.close()
      w.flip()
      s.close()
      w.close()
  test "shutdown rejects live resources":
    let s = newSurface(2,2)
    expect FigError: shutdown()
    s.close()
shutdown()

suite "simulation stress":
  test "one million updates stay in sync with the step counter":
    var sim = initSimulation(120)
    for i in 1..1_000_000:
      if sim.advance(1.0/120) != 1:
        fail()
        break
    check sim.tickCount == 1_000_000
    check sim.dropped == 0
