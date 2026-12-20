## check sdl input cycles

import std/[unittest, os]
import fig
const fixture = currentSourcePath().parentDir / "input_fixture.h"
proc keyEvent(key: cint,down,repeat: bool): bool {.importc: "fixture_key",header: fixture.}
proc buttonEvent(button: cint,down: bool): bool {.importc: "fixture_button",header: fixture.}
proc focusEvent(): bool {.importc: "fixture_focus",header: fixture.}
initialize(headless=true)
suite "SDL input cycles":
  test "keyboard press repeat release and chord":
    var input: Input
    var e: Event
    for cycle in 0..<100:
      input.beginFrame()
      check keyEvent(4,true,false)
      check keyEvent(7,true,false)
      check keyEvent(4,true,true)
      while pollEvent(e): input.update(e)
      check input.held(keyA) and input.held(keyD)
      check input.pressed(keyA) and input.pressed(keyD)
      input.beginFrame()
      check not input.pressed(keyA)
      check keyEvent(4,false,false)
      check keyEvent(7,false,false)
      while pollEvent(e): input.update(e)
      check input.released(keyA) and input.released(keyD)
      check not input.held(keyA) and not input.held(keyD)
  test "mouse buttons and focus release":
    var input: Input
    var e: Event
    for cycle in 0..<100:
      input.beginFrame()
      for b in 1..3: check buttonEvent(b.cint,true)
      while pollEvent(e): input.update(e)
      for b in 1..3:
        check input.mouseHeld(b) and input.mousePressed(b)
      input.beginFrame()
      for b in 1..3: check buttonEvent(b.cint,false)
      while pollEvent(e): input.update(e)
      for b in 1..3:
        check input.mouseReleased(b) and not input.mouseHeld(b)
    check keyEvent(4,true,false)
    check buttonEvent(1,true)
    while pollEvent(e): input.update(e)
    input.beginFrame()
    check focusEvent()
    while pollEvent(e): input.update(e)
    check input.released(keyA) and input.mouseReleased(1)
shutdown()
