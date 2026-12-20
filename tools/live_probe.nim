## live desktop integration probe. briefly toggles this window's fullscreen state.
import std/os
import fig

initialize()
let w = setMode(320,240,"Fig live integration probe")
let font = loadFont(currentSourcePath().parentDir / "../examples/assets/NotoSans-Regular.ttf",18)
let sound = tone(440,0.2)
var voice: Voice
var e: Event
var resizeEvents = 0
proc pump(ms: int) =
  let deadline = seconds()+ms.float/1000
  while seconds() < deadline:
    while pollEvent(e):
      if e.kind == windowResize: inc resizeEvents
    sleep(10)
proc verifyFrame() =
  w.fill(Black)
  draw.rectangle(w,Red,rect(140,100,40,40),true)
  let s = w.capture()
  try:
    let sz = s.size()
    let c = s.pixel(sz.w div 2,sz.h div 2)
    doAssert c.r > 240 and c.g < 15 and c.b < 15, "Readback mismatch: " & $c
    echo "Readback OK ",sz
  finally: s.close()
  w.flip()
try:
  echo "Video=",videoDriver()," renderer=",w.rendererName()
  w.setLogicalSize(320,240)
  pump(300)
  verifyFrame()
  w.resize(480,360)
  pump(500)
  echo "Resized window=",w.size()," pixels=",w.pixelSize()," resizeEvents=",resizeEvents
  verifyFrame()
  try:
    w.setVsync(true)
    verifyFrame()
    echo "VSync enabled"
  except FigError as e: echo "VSync unavailable: ",e.msg
  try:
    w.setFullscreen(true)
    pump(600)
    verifyFrame()
    echo "Fullscreen requested, size=",w.size()," pixels=",w.pixelSize()
  finally:
    w.setFullscreen(false)
    pump(500)
  let text = font.renderText("Live UTF-8 κόσμε",White)
  echo "Font surface=",text.size()
  text.close()
  voice = sound.play(volume=0.2)
  let deadline = seconds()+5
  while not voice.finished() and seconds() < deadline: sleep(20)
  doAssert voice.finished(), "Audio stream timed out"
  echo "Real audio stream completed"
  echo "Live probe passed"
finally:
  if voice != nil: voice.close()
  sound.close()
  font.close()
  w.close()
  shutdown()
