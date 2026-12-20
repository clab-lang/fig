## check display

import std/unittest
import fig
initialize()
suite "display":
  test "surface pixels, clipping and blit":
    let a = newSurface(8,8)
    let b = newSurface(8,8)
    a.fill(Black)
    a.setClip(rect(2,2,2,2))
    a.fill(Red)
    a.clearClip()
    check a.pixel(2,2) == Red
    check a.pixel(0,0) == Black
    b.fill(White)
    a.blit(b,0,0)
    check b.pixel(2,2) == Red
    a.close()
    b.close()
  test "surface alpha blending":
    let src = newSurface(2,2)
    let dst = newSurface(2,2)
    src.fill(Red)
    dst.fill(Black)
    src.setAlpha(128)
    src.blit(dst,0,0)
    let c = dst.pixel(0,0)
    check c.r in 120'u8..135'u8
    check c.g == 0
    src.close()
    dst.close()
  test "renderer readback":
    let w = setMode(32,32,"readback",hidden=true)
    w.fill(Black)
    draw.rectangle(w,Green,rect(4,4,8,8),true)
    let s = w.capture()
    check s.pixel(6,6) == Green
    check s.pixel(0,0) == Black
    s.close()
    w.close()
  test "window texture ownership":
    check videoDriver().len > 0
    let w = setMode(64,64,"test",hidden=true)
    check w.rendererName().len > 0
    let s = newSurface(4,4)
    s.fill(Green)
    let t = w.newTexture(s)
    expect FigError: w.close()
    w.fill(Black)
    t.blit(0,0,4,4)
    w.flip()
    t.close()
    s.close()
    w.close()
  test "automatic texture cleanup":
    block:
      let w = setMode(32,32,"scope",hidden=true)
      let s = newSurface(2,2)
      block:
        let t = w.newTexture(s)
        t.blit(0,0,2,2)
      w.close()
shutdown()
