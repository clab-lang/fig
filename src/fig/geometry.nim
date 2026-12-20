import std/math
import ./colors
type Vec2* = Point
func vec2*(x,y: SomeNumber): Vec2 {.inline.} = point(x,y)
func `+`*(a,b: Vec2): Vec2 {.inline.} = vec2(a.x+b.x,a.y+b.y)
func `-`*(a,b: Vec2): Vec2 {.inline.} = vec2(a.x-b.x,a.y-b.y)
func `*`*(a: Vec2,k: SomeNumber): Vec2 {.inline.} = vec2(a.x*k.cfloat,a.y*k.cfloat)
func `/`*(a: Vec2,k: SomeNumber): Vec2 {.inline.} = vec2(a.x/k.cfloat,a.y/k.cfloat)
func dot*(a,b: Vec2): float32 = a.x*b.x+a.y*b.y
func length*(a: Vec2): float32 = sqrt(a.dot(a))
func distance*(a,b: Vec2): float32 = (a-b).length
func normalized*(a: Vec2): Vec2 =
  let n = a.length
  if n == 0: vec2(0,0) else: a/n
func rotated*(a: Vec2,radians: float32): Vec2 =
  let c = cos(radians)
  let s = sin(radians)
  vec2(a.x*c-a.y*s,a.x*s+a.y*c)
func lerp*(a,b: Vec2,t: float32): Vec2 = a+(b-a)*t
func contains*(r: Rect,p: Vec2): bool =
  p.x >= r.x.float32 and p.y >= r.y.float32 and p.x < (r.x+r.w).float32 and p.y < (r.y+r.h).float32
func overlaps*(a,b: Rect): bool =
  a.w > 0 and a.h > 0 and b.w > 0 and b.h > 0 and a.x < b.x+b.w and b.x < a.x+a.w and a.y < b.y+b.h and b.y < a.y+a.h
func intersection*(a,b: Rect): Rect =
  let x = max(a.x,b.x)
  let y = max(a.y,b.y)
  rect(x,y,max(0,min(a.x+a.w,b.x+b.w)-x),max(0,min(a.y+a.h,b.y+b.h)-y))
func circlesOverlap*(a: Vec2,ar: float32,b: Vec2,br: float32): bool =
  ar >= 0 and br >= 0 and (a-b).dot(a-b) <= (ar+br)*(ar+br)

proc `+=`*(a: var Vec2, b: Vec2) {.inline.} = a = a+b
proc `-=`*(a: var Vec2, b: Vec2) {.inline.} = a = a-b
proc `*=`*(a: var Vec2, k: SomeNumber) {.inline.} = a = a*k
proc `/=`*(a: var Vec2, k: SomeNumber) {.inline.} = a = a/k
