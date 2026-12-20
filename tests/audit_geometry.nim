## check fractional sprite geometry

import std/unittest
import fig
suite "fractional sprite geometry":
  test "bounds enclose fractional extents":
    let s = newSprite(vec2(0.8,0.8),vec2(1,1))
    check s.bounds() == rect(0,0,2,2)
  test "sprite collision uses fractional positions":
    let a = newSprite(vec2(0.8,0),vec2(1,1))
    let b = newSprite(vec2(1.5,0),vec2(1,1))
    check a.collides(b)
    b.position.x = 1.8
    check not a.collides(b)
