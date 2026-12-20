## check geometry and drawing

import std/[unittest, math]
import fig
initialize()
suite "geometry and drawing":
  test "vectors and bounds":
    check vec2(3,4).length == 5
    check abs(vec2(1,0).rotated(PI.float32/2).y-1) < 0.001
    check vec2(0,0).normalized == vec2(0,0)
    check overlaps(rect(0,0,3,3),rect(2,2,3,3))
    check not overlaps(rect(0,0,3,3),rect(3,0,2,2))
    check intersection(rect(0,0,3,3),rect(2,2,3,3)) == rect(2,2,1,1)
    check circlesOverlap(vec2(0,0),1,vec2(2,0),1)
  test "raster shapes":
    let s = newSurface(40,40)
    s.fill(Black)
    circle(s,Red,vec2(10,10),5,true)
    check s.pixel(10,10) == Red
    check s.pixel(0,0) == Black
    polygon(s,Green,[vec2(20,20),vec2(35,20),vec2(20,35)])
    check s.pixel(22,22) == Green
    line(s,White,vec2(0,0),vec2(5,0))
    check s.pixel(3,0) == White
    roundedRectangle(s,Blue,rect(5,20,10,10),3,true)
    check s.pixel(10,25) == Blue
    s.close()
  test "window workload":
    let w = setMode(64,64,"draw",hidden=true)
    for i in 0..<1000:
      circle(w,Green,vec2(i mod 64,i mod 64),2,true)
    w.flip()
    w.close()
shutdown()
