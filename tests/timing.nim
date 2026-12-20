## check timing

import std/[unittest, math]
import fig
initialize(headless=true)
suite "timing":
  test "fixed step is deterministic":
    var f = initFixedStep(10,3)
    check f.advance(0.05) == 0
    check f.advance(0.25) == 3
    check abs(f.alpha) < 1e-8
    check f.advance(1.0) == 3
    check abs(f.dropped-0.7) < 1e-8
    expect FigError: discard f.advance(-1)
  test "timers":
    var t: Timers
    let once = t.schedule(0.2)
    let repeat = t.schedule(0.1,true)
    check t.advance(0.21) == @[once,repeat,repeat]
    t.cancel(repeat)
    check t.advance(1).len == 0
  test "frame limiter":
    var clock = initClock(100)
    let dt = clock.tick()
    check dt >= 0.008
    check dt < 1.0
  test "headless windows rejected":
    let s = newSurface(2,2)
    s.close()
    expect FigError: discard setMode(2,2,"no")
shutdown()
