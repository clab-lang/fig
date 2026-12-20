## translate sdl events and remember input changes between frames

import ./[native, core, display, colors]
type
  EventKind* = enum
    unknown, quit, windowClose, windowResize, focusGained, focusLost,
    keyDown, keyUp, mouseMove, mouseDown, mouseUp, mouseWheel, textInput,
    gamepadAdded, gamepadRemoved, gamepadAxis, gamepadDown, gamepadUp, custom
  GamepadAxis* = enum
    leftX, leftY, rightX, rightY, leftTrigger, rightTrigger
  GamepadButton* = enum
    padSouth, padEast, padWest, padNorth, padBack, padGuide, padStart,
    padLeftStick, padRightStick, padLeftShoulder, padRightShoulder,
    padDpadUp, padDpadDown, padDpadLeft, padDpadRight, padMisc1,
    padRightPaddle1, padLeftPaddle1, padRightPaddle2, padLeftPaddle2,
    padTouchpad, padMisc2, padMisc3, padMisc4, padMisc5, padMisc6
  MouseButton* = enum
    mouseLeft = 1, mouseMiddle, mouseRight, mouseX1, mouseX2
  Key* = distinct cint
  Event* = object
    kind*: EventKind
    window*, device*: uint32
    timestamp*: uint64
    code*, value*: int
    repeated*: bool
    position*, motion*: Point
    text*: string
  RawEvent {.importc: "FigEvent", header: bridge, bycopy.} = object
    kind, code, value, repeat: cint
    window, device: uint32
    time: uint64
    x,y,dx,dy: cfloat
    text: cstring
  Input* = object
    held, pressed, released: array[512,bool]
    mouseHeld, mousePressed, mouseReleased: array[8,bool]
    mouseWindow, keyboardWindow: uint32
    mouse*: Point
    wheel*: Point
    text*: string
    quitRequested*: bool
  EventType* = distinct uint32
  Gamepad* = ref object
    p: pointer

const
  keyA* = Key(4)
  keyD* = Key(7)
  keyS* = Key(22)
  keyW* = Key(26)
  keyEnter* = Key(40)
  keyEscape* = Key(41)
  keyBackspace* = Key(42)
  keyTab* = Key(43)
  keySpace* = Key(44)
  keyRight* = Key(79)
  keyLeft* = Key(80)
  keyDownArrow* = Key(81)
  keyUpArrow* = Key(82)
  keyLeftControl* = Key(224)
  keyLeftShift* = Key(225)
  keyLeftAlt* = Key(226)
  keyRightControl* = Key(228)
  keyRightShift* = Key(229)
  keyRightAlt* = Key(230)
  keyHome* = Key(74)
  keyDelete* = Key(76)
  keyEnd* = Key(77)

const
  keyB* = Key(5)
  keyC* = Key(6)
  keyE* = Key(8)
  keyF* = Key(9)
  keyG* = Key(10)
  keyH* = Key(11)
  keyI* = Key(12)
  keyJ* = Key(13)
  keyK* = Key(14)
  keyL* = Key(15)
  keyM* = Key(16)
  keyN* = Key(17)
  keyO* = Key(18)
  keyP* = Key(19)
  keyQ* = Key(20)
  keyR* = Key(21)
  keyT* = Key(23)
  keyU* = Key(24)
  keyV* = Key(25)
  keyX* = Key(27)
  keyY* = Key(28)
  keyZ* = Key(29)
  keyDigit0* = Key(39)
  keyDigit1* = Key(30)
  keyDigit2* = Key(31)
  keyDigit3* = Key(32)
  keyDigit4* = Key(33)
  keyDigit5* = Key(34)
  keyDigit6* = Key(35)
  keyDigit7* = Key(36)
  keyDigit8* = Key(37)
  keyDigit9* = Key(38)
  keyF1* = Key(58)
  keyF2* = Key(59)
  keyF3* = Key(60)
  keyF4* = Key(61)
  keyF5* = Key(62)
  keyF6* = Key(63)
  keyF7* = Key(64)
  keyF8* = Key(65)
  keyF9* = Key(66)
  keyF10* = Key(67)
  keyF11* = Key(68)
  keyF12* = Key(69)

proc rawEvent(wait: cint,e: ptr RawEvent): cint {.importc: "fig_event", header: bridge.}
proc registerRaw(): uint32 {.importc: "fig_register", header: bridge.}
proc postRaw(t: uint32,code: cint,window: uint32): bool {.importc: "fig_post", header: bridge.}
proc startTextRaw(w: pointer): bool {.importc: "SDL_StartTextInput", header: sdl.}
proc stopTextRaw(w: pointer): bool {.importc: "SDL_StopTextInput", header: sdl.}
proc padsRaw(n: ptr cint): ptr UncheckedArray[uint32] {.importc: "fig_gamepads", header: bridge.}
proc freeRaw(p: pointer) {.importc: "fig_free", header: bridge.}
proc padRaw(id: uint32): pointer {.importc: "fig_pad", header: bridge.}
proc padClose(p: pointer) {.importc: "fig_pad_close", header: bridge.}
proc close*(p: Gamepad) =
  ## release the controller handle when the game stops using it
  if p != nil and p.p != nil:
    padClose(p.p)
    p.p = nil
    release()
proc `=destroy`(p: typeof(Gamepad()[])) =
  if p.p != nil:
    padClose(p.p)
    release()

proc gamepads*(): seq[uint32] =
  ## list connected controller ids
  requireInit()
  var n: cint
  let p = padsRaw(addr n)
  if p == nil: fail("Discover gamepads")
  defer: freeRaw(p)
  for i in 0..<n.int: result.add(p[i])
proc openGamepad*(id: uint32): Gamepad =
  ## open a controller by id and close it after use
  requireInit()
  let p = padRaw(id)
  if p == nil: fail("Open gamepad")
  new(result)
  result.p = p
  retain()
proc startTextInput*(w: Window) =
  ## ask sdl to send typed characters to this window
  check(startTextRaw(w.windowPtr()),"Start text input")
proc stopTextInput*(w: Window) =
  ## stop receiving typed characters
  check(stopTextRaw(w.windowPtr()),"Stop text input")
proc newEventType*(): EventType =
  ## reserve a custom event number
  requireInit()
  let t = registerRaw()
  if t == high(uint32): fail("Register event")
  EventType(t)
proc post*(t: EventType,code: int,window = 0'u32) =
  ## queue a custom event with an integer code
  requireInit()
  check(postRaw(uint32(t),code.cint,window),"Post event")
proc nextEvent(e: var Event,wait: cint): bool =
  requireInit()
  var raw: RawEvent
  if rawEvent(wait,addr raw) == 0: return false
  e = Event(kind: EventKind(raw.kind),window:raw.window,device:raw.device,
    timestamp:raw.time,code:raw.code.int,value:raw.value.int,repeated:raw.repeat != 0,
    position:Point(x:raw.x,y:raw.y),motion:Point(x:raw.dx,y:raw.dy),
    text: (if raw.text == nil: "" else: $raw.text))
  true
proc pollEvent*(e: var Event): bool =
  ## take the next event without waiting
  nextEvent(e,0)
proc waitEvent*(e: var Event,timeoutMs = -1): bool =
  ## wait up to the timeout in milliseconds
  if timeoutMs == 0: return pollEvent(e)
  nextEvent(e,timeoutMs.cint)
proc beginFrame*(i: var Input) =
  ## clear single frame changes while keeping held buttons
  i.wheel = Point()
  i.text.setLen(0)
  i.pressed = default(typeof(i.pressed))
  i.released = default(typeof(i.released))
  i.mousePressed = default(typeof(i.mousePressed))
  i.mouseReleased = default(typeof(i.mouseReleased))
proc update*(i: var Input,e: Event) =
  ## apply the next event to the current input state
  case e.kind
  of quit, windowClose: i.quitRequested = true
  of keyDown, keyUp:
    i.keyboardWindow = e.window
    if e.code in 0..<512:
      if e.kind == keyDown:
        if not i.held[e.code] and not e.repeated: i.pressed[e.code] = true
        i.held[e.code] = true
      else:
        i.held[e.code] = false
        i.released[e.code] = true
  of mouseDown, mouseUp:
    i.mouseWindow = e.window
    i.mouse = e.position
    if e.code in 0..<8:
      i.mouseHeld[e.code] = e.kind == mouseDown
      if e.kind == mouseDown: i.mousePressed[e.code] = true
      else: i.mouseReleased[e.code] = true
  of mouseMove:
    i.mouseWindow = e.window
    i.mouse = e.position
  of mouseWheel:
    i.mouseWindow = e.window
    i.wheel.x += e.motion.x
    i.wheel.y += e.motion.y
  of textInput:
    i.keyboardWindow = e.window
    i.text.add e.text
  of focusLost:
    for k in 0..<512:
      if i.held[k]: i.released[k] = true
      i.held[k] = false
    for k in 0..<8:
      if i.mouseHeld[k]: i.mouseReleased[k] = true
      i.mouseHeld[k] = false
  else: discard
proc held*(i: Input,k: Key): bool =
  ## check whether this key is down
  int(k) in 0..<512 and i.held[int(k)]
proc pressed*(i: Input,k: Key): bool =
  ## check whether this key went down this frame
  int(k) in 0..<512 and i.pressed[int(k)]
proc released*(i: Input,k: Key): bool =
  ## check whether this key went up this frame
  int(k) in 0..<512 and i.released[int(k)]
proc mouseHeld*(i: Input,button: int): bool =
  ## check whether this mouse button is down
  button in 0..<8 and i.mouseHeld[button]
proc mousePressed*(i: Input,button: int): bool =
  ## check whether this mouse button went down this frame
  button in 0..<8 and i.mousePressed[button]
proc mouseReleased*(i: Input,button: int): bool =
  ## check whether this mouse button went up this frame
  button in 0..<8 and i.mouseReleased[button]

proc `==`*(a,b: Key): bool {.borrow.}
proc key*(e: Event): Key =
  ## read a keyboard event code as a key
  Key(e.code.cint)

proc axisRaw(p: pointer,axis: cint): cint {.importc: "fig_pad_axis", header: bridge.}
proc buttonRaw(p: pointer,button: cint): bool {.importc: "fig_pad_button", header: bridge.}
proc padAxis*(p: Gamepad,axis: GamepadAxis): float32 =
  ## read the current position of a controller axis
  if p == nil or p.p == nil: raise newException(FigError,"Gamepad is closed")
  let value = axisRaw(p.p,axis.ord.cint).float32
  if axis in {leftTrigger,rightTrigger}: max(0'f32,value/32767'f32)
  elif value < 0: value/32768'f32
  else: value/32767'f32
proc padButton*(p: Gamepad,button: GamepadButton): bool =
  ## check whether a controller button is down
  if p == nil or p.p == nil: raise newException(FigError,"Gamepad is closed")
  buttonRaw(p.p,button.ord.cint)
proc axis*(e: Event): GamepadAxis =
  ## decode the axis of a controller event
  if e.kind != gamepadAxis or e.code notin 0..5: raise newException(FigError,"Event is not a gamepad axis")
  GamepadAxis(e.code)
proc button*(e: Event): GamepadButton =
  ## decode the button of a controller event
  if e.kind notin {gamepadDown,gamepadUp} or e.code notin 0..25:
    raise newException(FigError,"Event is not a gamepad button")
  GamepadButton(e.code)

proc forWindow*(i: Input, windowId: uint32): Input =
  ## filter state for an optional UI window. event window zero is global.
  result = i
  if i.mouseWindow != 0 and i.mouseWindow != windowId:
    result.mouse = point(-1,-1)
    result.wheel = point(0,0)
    result.mouseHeld = default(typeof(result.mouseHeld))
    result.mousePressed = default(typeof(result.mousePressed))
    result.mouseReleased = default(typeof(result.mouseReleased))
  if i.keyboardWindow != 0 and i.keyboardWindow != windowId:
    result.held = default(typeof(result.held))
    result.pressed = default(typeof(result.pressed))
    result.released = default(typeof(result.released))
    result.text = ""
