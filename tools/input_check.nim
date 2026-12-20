## live input diagnostic. complete three press/release cycles per control.
import std/os
import fig

initialize()
let w = setMode(900,680,"Fig input verification")
w.setLogicalSize(900,680)
let font = loadFont(currentSourcePath().parentDir / "../examples/assets/NotoSans-Regular.ttf",22)
let keys = [keyA,keyS,keyD,keySpace]
let names = ["A","S","D","Space","Mouse left","Mouse middle","Mouse right"]
var completed: array[7,int]
var pending: array[7,bool]
var input: Input
var e: Event
var clock = initClock(60)
var chord = false
var wheel = false
var anomalies = 0
var repeats = 0
var focusLosses = 0
var labels: seq[tuple[t: Texture,w,h: int]]
var oldLines: seq[string]
let started = seconds()

proc refresh() =
  var lines = @["Fig live input check",
    "Press and release A, S, D and Space three times each.",
    "Click each mouse button three times. Hold A + D together.",
    "Scroll the wheel. F10 or Escape finishes the test."]
  for n in 0..<names.len:
    let heldNow = if n < 4: input.held(keys[n]) else: input.mouseHeld(n-3)
    lines.add (if completed[n] >= 3: "[OK] " else: "[  ] ") &
      names[n] & "   " & $completed[n] & "/3 cycles" &
      (if heldNow: "   HELD" else: "")
  lines.add "A + D chord: " & (if chord: "OK" else: "waiting") &
    "    Wheel: " & (if wheel: "OK" else: "waiting")
  lines.add "Repeats: " & $repeats & "    Focus losses: " & $focusLosses &
    "    State mismatches: " & $anomalies
  if lines == oldLines: return
  for item in labels: item.t.close()
  labels.setLen(0)
  for line in lines:
    let s = font.renderText(line,White)
    try:
      let sz = s.size()
      labels.add (w.newTexture(s),sz.w,sz.h)
    finally: s.close()
  oldLines = lines

proc mismatch(message: string) =
  inc anomalies
  echo "State mismatch: ",message
  stdout.flushFile()

try:
  refresh()
  while not input.quitRequested and seconds()-started < 900:
    discard clock.tick()
    input.beginFrame()
    while pollEvent(e):
      var index = -1
      if e.kind in {keyDown,keyUp}:
        for n,k in keys:
          if e.key == k: index = n
        if e.kind == keyDown and e.key in [keyEscape,keyF10]: input.quitRequested = true
      elif e.kind in {mouseDown,mouseUp} and e.code in 1..3:
        index = e.code+3
      let isKey = index >= 0 and index < 4
      let wasHeld = if index < 0: false
        elif isKey: input.held(keys[index])
        else: input.mouseHeld(index-3)
      input.update(e)
      if e.kind == focusLost:
        inc focusLosses
        pending = default(typeof(pending))
      if e.kind == mouseWheel and (e.motion.x != 0 or e.motion.y != 0):
        wheel = true
      if input.held(keyA) and input.held(keyD): chord = true
      if index >= 0:
        let down = e.kind in {keyDown,mouseDown}
        let nowHeld = if isKey: input.held(keys[index]) else: input.mouseHeld(index-3)
        if e.repeated:
          inc repeats
          if not nowHeld: mismatch(names[index] & " repeat without held state")
        elif down:
          if not nowHeld: mismatch(names[index] & " down not held")
          if not wasHeld:
            let pressed = if isKey: input.pressed(keys[index]) else: input.mousePressed(index-3)
            if not pressed: mismatch(names[index] & " missing pressed state")
            pending[index] = true
        else:
          if nowHeld: mismatch(names[index] & " up still held")
          if wasHeld:
            let released = if isKey: input.released(keys[index]) else: input.mouseReleased(index-3)
            if not released: mismatch(names[index] & " missing released state")
          if pending[index] and wasHeld:
            inc completed[index]
            echo names[index]," cycle ",completed[index]
            stdout.flushFile()
          pending[index] = false
    refresh()
    w.fill(rgb(18,22,32))
    for n,item in labels:
      item.t.blit(24.0,(18+n*42).float,item.w.float,item.h.float)
    w.flip()
finally:
  for item in labels: item.t.close()
  font.close()
  w.close()
  shutdown()
  var passed = chord and wheel and anomalies == 0
  for n in completed:
    if n < 3: passed = false
  echo "Input results: ",completed," chord=",chord," wheel=",wheel,
    " repeats=",repeats," focusLosses=",focusLosses," mismatches=",anomalies,
    " complete=",passed
  stdout.flushFile()
