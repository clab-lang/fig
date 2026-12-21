## Window and render coordinates remain aligned across presentation modes.
import std/unittest
import fig

suite "window coordinates":
  test "default scale and logical presentation round trip":
    initialize()
    try:
      let window = setMode(100,100,"Coordinate test",hidden=true)
      try:
        let p = vec2(20,30)
        check window.renderPosition(p) == p
        check window.windowPosition(p) == p
        window.setLogicalSize(50,50)
        let logical = window.renderPosition(p)
        check abs(logical.x-10) < 0.01
        check abs(logical.y-15) < 0.01
        check window.windowPosition(logical) == p
        window.setLogicalSize(0,0)
        check window.renderPosition(p) == p
      finally: window.close()
    finally: shutdown()
