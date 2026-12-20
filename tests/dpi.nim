## check that drawing and pointer coordinates share the same space

import std/[unittest, math, os]
import fig
from fig/display import rendererPtr, windowPtr

const fixture = currentSourcePath().parentDir / "dpi_fixture.h"
proc software() {.importc:"dpi_software",header:fixture.}
proc resetDriver() {.importc:"dpi_reset",header:fixture.}
proc motion(r,w: pointer,x,y: float32): bool {.importc:"dpi_motion",header:fixture.}
proc click(r,w: pointer,x,y: float32): bool {.importc:"dpi_button",header:fixture.}

suite "logical presentation":
  test "letterboxed pointer events match drawing coordinates after resize":
    initialize()
    try:
      let w = setMode(400,200,"logical",hidden=true)
      try:
        w.setLogicalSize(100,100)
        for size in [(400,200),(300,300),(500,200)]:
          w.resize(size[0],size[1])
          # drain window events before adding synthetic pointer events
          var event: Event
          while pollEvent(event): discard
          w.setLogicalSize(100,100)
          check motion(w.rendererPtr(),w.windowPtr(),75,25)
          check click(w.rendererPtr(),w.windowPtr(),75,25)
          var moved, pressed: bool
          while pollEvent(event):
            if event.window == w.id() and event.kind in {mouseMove,mouseDown}:
              check abs(event.position.x-75) < 1
              check abs(event.position.y-25) < 1
              if event.kind == mouseMove: moved = true
              else: pressed = true
          check moved and pressed
      finally: w.close()
    finally: shutdown()

  test "textures and clipping scale with the logical canvas":
    software()
    defer: resetDriver()
    initialize()
    try:
      let w = setMode(400,200,"logical pixels",hidden=true)
      try:
        w.setLogicalSize(100,100)
        let surface = newSurface(2,2)
        defer: surface.close()
        surface.fill(Red)
        let texture = w.newTexture(surface)
        defer: texture.close()
        for dimensions in [(400,200),(300,300)]:
          w.resize(dimensions[0],dimensions[1])
          var event: Event
          while pollEvent(event): discard
          w.setLogicalSize(100,100)
          w.fill(Black)
          w.setClip(rect(60,10,15,30))
          texture.blit(60,10,30,30)
          w.clearClip()
          let pixels = w.capture()
          try:
            let size = pixels.size()
            check size.w >= 100 and size.h >= 100
            # capture returns the physical pixels of the logical viewport
            check pixels.pixel(size.w*65 div 100,size.h*25 div 100).r > 240
            check pixels.pixel(size.w*85 div 100,size.h*25 div 100).r < 10
          finally: pixels.close()
      finally: w.close()
    finally: shutdown()

  test "text uses the same logical coordinates as shapes":
    software()
    defer: resetDriver()
    initialize()
    try:
      let w = setMode(400,200,"logical text",hidden=true)
      try:
        w.setLogicalSize(100,100)
        check w.logicalSize() == (100,100)
        let font = loadFont("src/fig/assets/NotoSans-Regular.ttf",16)
        defer: font.close()
        w.fill(Black)
        w.drawText(font,"Hi",White,40,30)
        let pixels = w.capture()
        try:
          let sz = pixels.size()
          var lit = 0
          for y in sz.h*30 div 100..<sz.h*60 div 100:
            for x in sz.w*40 div 100..<sz.w*70 div 100:
              if pixels.pixel(x,y).r > 100: inc lit
          check lit > 0
        finally: pixels.close()
      finally: w.close()
    finally: shutdown()
