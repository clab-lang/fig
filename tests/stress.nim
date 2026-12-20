## check resource stress

import std/unittest
import fig
initialize()
suite "resource stress":
  test "repeated windows and textures":
    for i in 0..<100:
      let w = setMode(32,32,"stress",hidden=true)
      let s = newSurface(4,4)
      for j in 0..<10:
        let t = w.newTexture(s)
        t.blit(0,0,4,4)
        t.close()
      w.flip()
      s.close()
      w.close()
  test "shutdown rejects live resources":
    let s = newSurface(2,2)
    expect FigError: shutdown()
    s.close()
shutdown()
