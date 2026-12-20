## check images

import std/[unittest, os]
import fig
initialize()
suite "images":
  test "round trips":
    let s = newSurface(3,2)
    s.fill(Black)
    s.setPixel(1,0,Red)
    for format in [png,bmp,jpeg]:
      let path = ".build/test-" & $format & ".img"
      s.saveImage(path,format)
      let loaded = loadImage(path)
      check loaded.size() == (3,2)
      if format != jpeg: check loaded.pixel(1,0).r == 255
      loaded.close()
      removeFile(path)
    s.close()
  test "transforms and bulk pixels":
    let s = newSurface(3,2)
    s.fill(Black)
    withPixels(s,p):
      p[0,0] = Green
      check p[0,0] == Green
    let f = s.flipped(horizontal=true)
    check f.pixel(2,0) == Green
    let c = s.crop(rect(0,0,2,2))
    check c.pixel(0,0) == Green
    let r = s.rotated(90)
    check r.size() == (2,3)
    check r.pixel(1,0) == Green
    let z = s.scaled(6,4)
    check z.size() == (6,4)
    z.close()
    r.close()
    c.close()
    f.close()
    s.close()
  test "locked surfaces reject unsafe operations":
    let s = newSurface(2,2)
    withPixels(s,p):
      p[0,0] = Red
      expect FigError: s.close()
      expect FigError: s.fill(Black)
    check s.pixel(0,0) == Red
    s.close()
  test "missing image":
    expect FigError: discard loadImage("no-such-image.png")
shutdown()
