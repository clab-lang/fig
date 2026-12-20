## check sprites

import std/unittest
import fig
initialize(headless=true)
suite "sprites":
  test "masks":
    var a = newMask(4,4)
    var b = newMask(2,2)
    a[2,2] = true
    b[0,0] = true
    check maskOverlap(a,b,2,2)
    check not maskOverlap(a,b,0,0)
    a[2,2] = false
    check not maskOverlap(a,b,2,2)
  test "groups and collisions":
    var g: Group
    let a = newSprite(vec2(-2,0),vec2(4,4))
    let b = newSprite(vec2(1,0),vec2(4,4))
    a.velocity = vec2(2,0)
    g.add(a)
    g.add(b)
    check a.collides(b)
    check a.circleCollides(b)
    g.update(1)
    check a.position == vec2(0,0)
    var index = initSpatialIndex(2)
    index.rebuild(g)
    check index.query(rect(-1,-1,5,6)).len == 2
    b.alive = false
    g.update(0)
    check g.len == 1
shutdown()

suite "mask bounds":
  test "reject overflow before allocating":
    expect FigError: discard newMask(high(int),2)
    let small = newMask(2,2)
    check not maskOverlap(small,small,high(int),high(int))
