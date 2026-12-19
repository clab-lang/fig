import ./[native, core, display, colors]
type
  EventKind* = enum
    unknown, quit, windowClose, windowResize, focusGained, focusLost,
    keyDown, keyUp, mouseMove, mouseDown, mouseUp, mouseWheel, textInput,
    gamepadAdded, gamepadRemoved, gamepadAxis, gamepadDown, gamepadUp, custom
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
    mouse*: Point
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
  keySpace* = Key(44)
  keyRight* = Key(79)
  keyLeft* = Key(80)
  keyDownArrow* = Key(81)
  keyUpArrow* = Key(82)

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
  if p != nil and p.p != nil:
    padClose(p.p)
    p.p = nil
    release()
proc `=destroy`(p: typeof(Gamepad()[])) =
  if p.p != nil:
    padClose(p.p)
    release()

proc gamepads*(): seq[uint32] =
  requireInit()
  var n: cint
  let p = padsRaw(addr n)
  if p == nil: fail("Discover gamepads")
  defer: freeRaw(p)
  for i in 0..<n.int: result.add(p[i])
proc openGamepad*(id: uint32): Gamepad =
  requireInit()
  let p = padRaw(id)
  if p == nil: fail("Open gamepad")
  new(result)
  result.p = p
  retain()
proc startTextInput*(w: Window) = check(startTextRaw(w.windowPtr()),"Start text input")
proc stopTextInput*(w: Window) = check(stopTextRaw(w.windowPtr()),"Stop text input")
proc newEventType*(): EventType =
  requireInit()
  let t = registerRaw()
  if t == high(uint32): fail("Register event")
  EventType(t)
proc post*(t: EventType,code: int,window = 0'u32) =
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
proc pollEvent*(e: var Event): bool = nextEvent(e,0)
proc waitEvent*(e: var Event,timeoutMs = -1): bool =
  if timeoutMs == 0: return pollEvent(e)
  nextEvent(e,timeoutMs.cint)
proc beginFrame*(i: var Input) =
  i.pressed = default(typeof(i.pressed))
  i.released = default(typeof(i.released))
  i.mousePressed = default(typeof(i.mousePressed))
  i.mouseReleased = default(typeof(i.mouseReleased))
proc update*(i: var Input,e: Event) =
  case e.kind
  of quit, windowClose: i.quitRequested = true
  of keyDown, keyUp:
    if e.code in 0..<512:
      if e.kind == keyDown:
        if not i.held[e.code] and not e.repeated: i.pressed[e.code] = true
        i.held[e.code] = true
      else:
        i.held[e.code] = false
        i.released[e.code] = true
  of mouseDown, mouseUp:
    i.mouse = e.position
    if e.code in 0..<8:
      i.mouseHeld[e.code] = e.kind == mouseDown
      if e.kind == mouseDown: i.mousePressed[e.code] = true
      else: i.mouseReleased[e.code] = true
  of mouseMove: i.mouse = e.position
  of focusLost:
    for k in 0..<512:
      if i.held[k]: i.released[k] = true
      i.held[k] = false
    for k in 0..<8:
      if i.mouseHeld[k]: i.mouseReleased[k] = true
      i.mouseHeld[k] = false
  else: discard
proc held*(i: Input,k: Key): bool = int(k) in 0..<512 and i.held[int(k)]
proc pressed*(i: Input,k: Key): bool = int(k) in 0..<512 and i.pressed[int(k)]
proc released*(i: Input,k: Key): bool = int(k) in 0..<512 and i.released[int(k)]
proc mouseHeld*(i: Input,button: int): bool = button in 0..<8 and i.mouseHeld[button]
proc mousePressed*(i: Input,button: int): bool = button in 0..<8 and i.mousePressed[button]
proc mouseReleased*(i: Input,button: int): bool = button in 0..<8 and i.mouseReleased[button]
