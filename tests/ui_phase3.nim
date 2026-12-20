## check optional ui

import std/[unittest, math]
import fig
import fig/ui

suite "optional UI":
  test "interaction, focus, editing, nesting, and ownership":
    var state = initUi()
    var checked = false
    var speed = 0.0
    var value = "a"
    var selected = 0
    var frame = 0
    var clicks = 0
    gameWithFps(320,240,"UI test",0):
      background Black
      case frame
      of 0:
        input.update(Event(kind: mouseDown, code: 1, position: vec2(30,30)))
      of 1:
        input.update(Event(kind: mouseUp, code: 1, position: vec2(30,30)))
      of 2:
        input.update(Event(kind: mouseDown, code: 1, position: vec2(150,30)))
      of 3:
        input.update(Event(kind: mouseUp, code: 1, position: vec2(150,30)))
      of 4:
        input.update(Event(kind: mouseDown, code: 1, position: vec2(30,150)))
      of 5:
        input.update(Event(kind: mouseUp, code: 1, position: vec2(30,150)))
        input.update(Event(kind: textInput, text: "é"))
      of 6:
        input.update(Event(kind: keyDown, code: keyBackspace.int))
      else: discard
      uiFrame(state,window,input):
        at(rect(10,10,100,40))
        if button("Go"): inc clicks
        at(rect(120,10,180,40))
        discard slider("Speed",speed,0,10)
        # text field consumes a label row before its editor.
        panel("Editor",rect(0,65,120,115)):
          discard textField("Name",value)
        at(rect(120,50,100,28))
        discard checkbox("Check",checked)
        panel("Outer",rect(10,130,200,100)):
          panel("Inner",rect(15,140,160,70)):
            label("Nested")
      if frame == 1: check clicks == 1
      if frame == 3:
        check speed > 0
        check state.mouseCaptured()
      if frame == 5: check value == "aé"
      if frame == 6:
        check value == "a"
        stopGame()
      inc frame
    # the game owns and closes the UI resources.
    state.close()
    check not state.mouseCaptured()

  test "graphs handle invalid and large data and camera does not affect UI":
    var state = initUi(lightTheme())
    let values = @[NaN, Inf, 2.0, 2.0, -Inf]
    let large = newSeq[float](100000)
    gameWithFps(320,240,"Graphs",0):
      background Black
      let camera = initCamera(vec2(100,100),2)
      withCamera(camera):
        uiFrame(state,window,input):
          at(rect(0,0,100,30))
          label("Screen")
          at(rect(0,30,140,100))
          plot("Invalid",values)
          at(rect(140,30,140,100))
          histogram("Large",large)
      let shot = window.capture()
      check shot.pixel(5,5).a == 255
      shot.close()
      stopGame()

  test "layout restoration on exception":
    var state = initUi()
    expect ValueError:
      gameWithFps(160,120,"Cleanup",0):
        uiFrame(state,window,input):
          scrollPanel("Scroll",rect(0,0,120,100)):
            row(30):
              nextSize(40,20)
              label("A")
            raise newException(ValueError,"test")
    state.close()

  test "keyboard traversal and clipped drawing":
    var state = initUi()
    var frame = 0
    var activated = false
    gameWithFps(200,160,"Navigation",0):
      background Black
      if frame == 1:
        input.update(Event(kind:keyDown,code:keyTab.int))
      if frame == 2:
        input.update(Event(kind:keyDown,code:keyEnter.int))
      uiFrame(state,window,input):
        at(rect(10,10,80,30))
        if button("First"): activated = true
        at(rect(100,10,80,30))
        discard button("Second")
        panel("Clip",rect(10,60,70,60)):
          at(rect(120,70,40,30))
          discard button("Outside")
      let shot = window.capture()
      check shot.pixel(140,80).r == 0
      shot.close()
      if frame == 2:
        check activated
        check state.keyboardCaptured()
        stopGame()
      inc frame

  test "other windows do not activate controls":
    var state = initUi()
    var frame = 0
    var activated = false
    gameWithFps(160,120,"Window filtering",0):
      input.update(Event(kind: (if frame == 0: mouseDown else: mouseUp),
                         window: window.id()+1,code:1,position:vec2(30,30)))
      uiFrame(state,window,input):
        at(rect(10,10,100,40))
        if button("Button"): activated = true
      inc frame
      if frame == 2:
        check not activated
        check not state.mouseCaptured()
        stopGame()

  test "cleanup continues when a callback fails":
    var cleaned = false
    expect ValueError:
      gameWithFps(100,100,"Cleanup callbacks",0):
        onGameClose(proc() = raise newException(ValueError,"callback"))
        onGameClose(proc() = cleaned = true)
        stopGame()
    check cleaned

  test "release over a slider after pressing elsewhere leaves it unchanged":
    let state = initUi()
    var speed = 0.25
    gameWithFps(180,100,"release",0):
      input.update(Event(kind: mouseUp, code: 1, position: vec2(85,20)))
      uiFrame(state,window,input):
        at(rect(0,0,100,40))
        check not slider("Speed",speed,0,1)
      check speed == 0.25
      stopGame()

  test "lazy default frame resets layout and releases the game":
    var speed = 1.0
    var frame = 0
    gameWithFps(320,180,"Demo",0):
      background Black
      at(rect(0,0,100,40))
      slider("Speed",speed,0,10)
      circle(mouse.position, speed * 10, Red)
      inc frame
      if frame == 3: stopGame()
    check frame == 3
