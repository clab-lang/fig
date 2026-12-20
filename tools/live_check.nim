## interactive diagnostic. follow the on-screen prompts. escape exits.
import std/os
import fig

initialize()
let w = setMode(800,600,"Fig live verification")
w.setLogicalSize(800,600)
let font = loadFont(currentSourcePath().parentDir / "../examples/assets/NotoSans-Regular.ttf",20)
let sound = tone(440,0.35)
var voice: Voice
var labels: seq[Texture]
var previous: seq[string]
var input: Input
var event: Event
var clock = initClock(60)
var flags: array[9,bool]
var fullscreen = false
var vsync = false
var textCount = 0
var mouse = vec2(400,500)
var readback = false
var audioStarted = false
var controllerCount = 0
let start = seconds()

proc mark(index: int,label: string) =
  if not flags[index]:
    flags[index] = true
    echo "Observed: ",label
    stdout.flushFile()

proc refresh() =
  var lines = @["Fig live verification  |  " & videoDriver() & " / " & w.rendererName(),
    "Follow the prompts. Escape exits. Window closes after 3 minutes."]
  let prompts = ["Confirm shapes and readable text with C",
    "Press any key",
    "Click or move the mouse",
    "Scroll the mouse wheel",
    "Resize the window",
    "Press F11 to toggle fullscreen",
    "Press V to toggle VSync",
    "Press Space to play a short tone",
    "Type a character for text input"]
  for n in 0..<prompts.len:
    lines.add (if flags[n]: "[OK] " else: "[  ] ") & prompts[n]
  lines.add "Gamepads detected at start: " & $controllerCount & "  |  Mouse follows pointer"
  if lines == previous: return
  for t in labels: t.close()
  labels.setLen(0)
  for line in lines:
    let s = font.renderText(line,White)
    try: labels.add w.newTexture(s)
    finally: s.close()
  previous = lines

try:
  controllerCount = gamepads().len
  echo "Video: ",videoDriver()," renderer: ",w.rendererName()," gamepads: ",controllerCount
  w.startTextInput()
  refresh()

  while not input.quitRequested and seconds()-start < 180:
    discard clock.tick()
    input.beginFrame()
    while pollEvent(event):
      input.update(event)
      case event.kind
      of keyDown:
        if not event.repeated:
          mark(1,"keyboard")
          if event.key == keyC: mark(0,"user confirmed visual quality")
          if event.key == keyF11:
            fullscreen = not fullscreen
            try:
              w.setFullscreen(fullscreen)
              mark(5,"fullscreen request")
            except FigError as e: echo e.msg
          if event.key == keyV:
            vsync = not vsync
            try:
              w.setVsync(vsync)
              mark(6,"VSync request")
            except FigError as e: echo e.msg
          if event.key == keySpace:
            try:
              if voice != nil: voice.close()
              voice = sound.play(volume=0.3)
              audioStarted = true
              mark(7,"audio playback started")
            except FigError as e: echo e.msg
      of mouseMove, mouseDown, mouseUp:
        mouse = event.position
        mark(2,"mouse")
      of mouseWheel: mark(3,"scroll")
      of windowResize: mark(4,"resize")
      of textInput:
        inc textCount
        mark(8,"UTF-8 text event")
      of gamepadDown, gamepadUp, gamepadAxis:
        echo "Gamepad input: ",event.kind," device=",event.device
      else: discard
    if input.pressed(keyEscape): break
    w.fill(rgb(18,22,32))
    for n,t in labels:
      t.blit(24.0,(18+n*36).float, (font.measure(previous[n]).w).float,
        (font.measure(previous[n]).h).float)
    draw.circle(w,Green,vec2(700,500),28,true)
    draw.rectangle(w,Blue,rect(630,460,40,40),true)
    draw.circle(w,Red,mouse,7,true)
    if not readback:
      try:
        let s = w.capture()
        echo "Renderer readback size: ",s.size()
        s.close()
        readback = true
      except FigError as e:
        echo "Readback failed: ",e.msg
        readback = true
    w.flip()
  w.stopTextInput()
finally:
  for t in labels: t.close()
  if voice != nil: voice.close()
  sound.close()
  font.close()
  w.close()
  shutdown()
  echo "Results: ",flags," textEvents=",textCount," audioStarted=",audioStarted
  stdout.flushFile()
