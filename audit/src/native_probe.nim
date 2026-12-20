## run the native probe diagnostic for the original performance audit

import std/[os, strutils, json]
import fig
const glHeader = currentSourcePath().parentDir / "glinfo.h"
proc fullscreenFlag(id: uint32): cint {.importc:"audit_fullscreen",header:glHeader.}
proc glString(name: uint32): cstring {.importc:"audit_gl_string",header:glHeader.}
initialize()
let w = setMode(640,480,"Fig native audit")
let font = loadFont("examples/assets/NotoSans-Regular.ttf",20)
let image = newSurface(16,16)
image.fill(Red)
let tex = w.newTexture(image)
var events = 0
proc pump(ms: int) =
  let endTime = seconds()+ms.float/1000
  var e: Event
  while seconds() < endTime:
    while pollEvent(e):
      if e.kind == windowResize: inc events
    sleep(10)
proc frame() =
  w.fill(Black)
  tex.blit(20,20,32,32)
  w.drawText(font,"Native Fig text",White,80,20)
  let screen = w.capture()
  let sz = screen.size()
  let c = screen.pixel(25,25)
  doAssert c.r > 240 and c.g < 15, "Native texture readback mismatch"
  var whitePixels = 0
  for y in 20..<min(60,sz.h):
    for x in 80..<min(260,sz.w):
      let pixel = screen.pixel(x,y)
      if pixel.r > 220 and pixel.g > 220 and pixel.b > 220: inc whitePixels
  doAssert whitePixels > 0, "Native text readback mismatch"
  screen.close()
  w.flip()
try:
  frame()
  var glRenderer = "unavailable"
  if w.rendererName() == "opengl":
    let value = glString(0x1F01)
    if value != nil: glRenderer = $value
  pump(150)
  w.resize(800,600)
  pump(250)
  frame()
  let resized = w.size()
  let pixels = w.pixelSize()
  var vsync = false
  try: w.setVsync(true); vsync = true
  except FigError: discard
  var fullscreen = false
  try:
    w.setFullscreen(true)
    pump(250)
    frame()
    fullscreen = fullscreenFlag(w.id()) != 0
    doAssert fullscreen, "Fullscreen flag was not set"
  finally:
    w.setFullscreen(false)
    pump(150)
  echo $(%*{"video":videoDriver(),"renderer":w.rendererName(),"gl_renderer":glRenderer,"window_size":[resized.w,resized.h],
    "pixel_size":[pixels.w,pixels.h],"resize_events":events,"vsync_requested":vsync,
    "fullscreen_readback":fullscreen,"text_and_texture_rendered":true})
finally:
  tex.close()
  image.close()
  font.close()
  w.close()
  shutdown()
