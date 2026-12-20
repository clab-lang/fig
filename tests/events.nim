## check events

import std/unittest
import fig
import fig/native
proc testKey(code,down: cint): bool {.importc: "fig_test_key", header: bridge.}
initialize()
suite "events":
  test "custom events":
    let t = newEventType()
    post(t,42)
    var e: Event
    var found = false
    while pollEvent(e):
      if e.kind == custom and e.value == int(uint32(t)):
        check e.code == 42
        found = true
    check found
  test "key transitions and focus loss":
    var i: Input
    var e: Event
    check testKey(4,1)
    while pollEvent(e): i.update(e)
    check i.held(keyA)
    check i.pressed(keyA)
    i.beginFrame()
    check not i.pressed(keyA)
    i.update(Event(kind: focusLost))
    check i.released(keyA)
    check not i.held(keyA)
  test "typed gamepad events":
    check Event(kind:gamepadAxis,code:2).axis == rightX
    check Event(kind:gamepadDown,code:0).button == padSouth
    expect FigError: discard Event(kind:keyDown,code:4).axis
  test "gamepad discovery":
    discard gamepads()
shutdown()
