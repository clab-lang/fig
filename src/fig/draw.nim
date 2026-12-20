## immediate drawing onto windows or CPU surfaces.
import std/[math, algorithm]
import ./[native, core, colors, display, geometry]

type Target = Window | Surface

proc span[T: Target](t: T,c: Color,x,y,w,h: int) =
  if w <= 0 or h <= 0: return
  let r = rect(x,y,w,h)
  when T is Window:
    check(native.renderRect(t.rendererPtr(),r),"Draw rectangle")
  else:
    var a = r
    check(native.surfaceFill(t.surfacePtr(),c,addr a),"Draw surface rectangle")

proc prepare[T: Target](t: T,c: Color) =
  when T is Window:
    check(native.drawColor(t.rendererPtr(),c),"Set drawing color")

proc rectangle*[T: Target](t: T,c: Color,r: Rect,filled = false,thickness = 1) =
  ## draw a box from its top left corner
  if r.w <= 0 or r.h <= 0 or thickness <= 0: return
  prepare(t,c)
  let k = min(thickness,min(r.w.int,r.h.int))
  if filled or k*2 >= min(r.w.int,r.h.int):
    span(t,c,r.x.int,r.y.int,r.w.int,r.h.int)
  else:
    span(t,c,r.x.int,r.y.int,r.w.int,k)
    span(t,c,r.x.int,r.y.int+r.h.int-k,r.w.int,k)
    span(t,c,r.x.int,r.y.int+k,k,r.h.int-2*k)
    span(t,c,r.x.int+r.w.int-k,r.y.int+k,k,r.h.int-2*k)

proc polygon*[T: Target](t: T,c: Color,points: openArray[Point],filled = true)

proc line*[T: Target](t: T,c: Color,a,b: Point,thickness = 1) =
  ## connect two endpoints with the requested thickness
  if thickness <= 0: return
  prepare(t,c)
  when T is Window:
    if thickness == 1:
      check(native.renderLine(t.rendererPtr(),a,b),"Draw line")
      return
  let d = b-a
  let n = d.length
  if n == 0:
    span(t,c,round(a.x).int,round(a.y).int,thickness,thickness)
  elif thickness > 1:
    let normal = vec2(-d.y/n,d.x/n)*(thickness.float32/2)
    let corners = [a+normal,b+normal,b-normal,a-normal]
    polygon(t,c,corners,true)
  else:
    var x = round(a.x).int
    var y = round(a.y).int
    let bx = round(b.x).int
    let by = round(b.y).int
    let dx = abs(bx-x)
    let dy = -abs(by-y)
    let sx = if x < bx: 1 else: -1
    let sy = if y < by: 1 else: -1
    # track how far the pixel path has drifted from the ideal line
    var err = dx+dy
    while true:
      span(t,c,x,y,1,1)
      if x == bx and y == by: break
      let e = 2*err
      if e >= dy: err += dy; x += sx
      if e <= dx: err += dx; y += sy

proc polyline*[T: Target](t: T,c: Color,points: openArray[Point],thickness = 1,closed = false) =
  ## join consecutive points and optionally close the path
  if points.len < 2: return
  for i in 1..<points.len: line(t,c,points[i-1],points[i],thickness)
  if closed: line(t,c,points[^1],points[0],thickness)

proc polygon*[T: Target](t: T,c: Color,points: openArray[Point],filled = true) =
  ## connect the vertices and optionally fill the interior
  if points.len < 3: return
  if not filled:
    polyline(t,c,points,closed=true)
    return
  prepare(t,c)
  var low = points[0].y
  var high = low
  for p in points:
    low = min(low,p.y)
    high = max(high,p.y)
  # pair the sorted edge crossings to fill only the inside of each row
  var crossings = newSeq[float32](points.len)
  for y in ceil(low).int..<ceil(high).int:
    let fy = y.float32 + 0.5
    var count = 0
    for i in 0..<points.len:
      let a = points[i]
      let b = points[(i+1) mod points.len]
      if (a.y <= fy and b.y > fy) or (b.y <= fy and a.y > fy):
        crossings[count] = a.x+(fy-a.y)*(b.x-a.x)/(b.y-a.y)
        inc count
    crossings.toOpenArray(0,max(0,count-1)).sort()
    var j = 0
    while j+1 < count:
      let x = ceil(crossings[j]-0.5).int
      let endX = ceil(crossings[j+1]-0.5).int
      span(t,c,x,y,endX-x,1)
      j += 2

proc ellipse*[T: Target](t: T,c: Color,center: Point,rx,ry: int,filled = false,thickness = 1) =
  ## draw around a center using separate horizontal and vertical radii
  if rx <= 0 or ry <= 0 or thickness <= 0: return
  prepare(t,c)
  let cx = round(center.x).int
  let cy = round(center.y).int
  let ix = rx-thickness
  let iy = ry-thickness
  for y in -ry..ry:
    # solve the ellipse equation for the width of this row
    let outer = floor(rx.float * sqrt(max(0.0,1.0-(y.float/ry.float)^2))).int
    if filled or ix <= 0 or iy <= 0 or abs(y) >= iy:
      span(t,c,cx-outer,cy+y,2*outer+1,1)
    else:
      let inner = min(outer, floor(ix.float * sqrt(max(0.0,1.0-(y.float/iy.float)^2))).int)
      span(t,c,cx-outer,cy+y,outer-inner,1)
      span(t,c,cx+inner+1,cy+y,outer-inner,1)

proc circle*[T: Target](t: T,c: Color,center: Point,radius: int,filled = false,thickness = 1) =
  ## draw around a center using one radius
  ellipse(t,c,center,radius,radius,filled,thickness)

proc roundedRectangle*[T: Target](t: T,c: Color,r: Rect,radius: int,filled = false,thickness = 1) =
  ## round the corners of a box
  if r.w <= 0 or r.h <= 0 or thickness <= 0: return
  let rad = clamp(radius,0,min(r.w.int,r.h.int) div 2)
  if rad == 0:
    rectangle(t,c,r,filled,thickness)
    return
  prepare(t,c)
  for y in 0..<r.h.int:
    let d = max(0,max(rad-y, y-(r.h.int-1-rad)))
    let inset = rad - floor(sqrt(max(0.0,rad.float^2-d.float^2))).int
    let w = r.w.int-2*inset
    if filled or y < thickness or y >= r.h.int-thickness:
      span(t,c,r.x.int+inset,r.y.int+y,w,1)
    else:
      span(t,c,r.x.int+inset,r.y.int+y,min(thickness,w),1)
      span(t,c,r.x.int+max(inset,r.w.int-inset-thickness),r.y.int+y,min(thickness,w),1)

proc rectangles*(t: Window,c: Color,items: openArray[Rect]) =
  ## batch filled rectangles with a single renderer call.
  if items.len == 0: return
  prepare(t,c)
  check(native.renderRects(t.rendererPtr(),unsafeAddr items[0],items.len.cint),"Draw rectangles")
