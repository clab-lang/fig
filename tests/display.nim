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
  test "window texture ownership":
    let w = setMode(64,64,"test",hidden=true)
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
