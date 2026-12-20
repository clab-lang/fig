## group moving objects and narrow collision searches with a grid

import std/[algorithm, tables, sets, math, sequtils]
import ./[colors, geometry, display, draw, core]
type
  Mask* = object
    w*, h*: int
    bits: seq[uint64]
  Sprite* = ref object
    position*, velocity*, size*: Vec2
    color*: Color
    texture*: Texture
    layer*: int
    alive*: bool
  Group* = object
    items: seq[Sprite]
    members: HashSet[pointer]
  SpatialIndex* = object
    cell: int
    cells: Table[(int,int),seq[Sprite]]

proc newMask*(w,h: int): Mask =
  ## pack each row of pixels into a continuous stream of bits
  if w <= 0 or h <= 0: raise newException(FigError,"Mask dimensions must be positive")
  if w > (high(int)-63) div h: raise newException(FigError,"Mask dimensions overflow")
  result.w = w
  result.h = h
  result.bits = newSeq[uint64]((w*h+63) div 64)
proc `[]`*(m: Mask,x,y: int): bool =
  ## read the value at a pixel coordinate
  if x notin 0..<m.w or y notin 0..<m.h: return false
  let i = y*m.w+x
  (m.bits[i div 64] and (1'u64 shl (i mod 64))) != 0
proc `[]=`*(m: var Mask,x,y: int,v: bool) =
  ## change the value at a pixel coordinate
  if x notin 0..<m.w or y notin 0..<m.h: raise newException(IndexDefect,"Mask coordinate outside bounds")
  let i = y*m.w+x
  let bit = 1'u64 shl (i mod 64)
  if v: m.bits[i div 64] = m.bits[i div 64] or bit
  else: m.bits[i div 64] = m.bits[i div 64] and not bit
proc maskFromSurface*(s: Surface,threshold: uint8 = 127): Mask =
  ## mark pixels whose opacity exceeds the threshold
  let sz = s.size()
  result = newMask(sz.w,sz.h)
  # sDL pixel reads also support surfaces with different internal formats.
  for y in 0..<sz.h:
    for x in 0..<sz.w:
      result[x,y] = s.pixel(x,y).a > threshold
proc maskOverlap*(a,b: Mask,offsetX,offsetY: int): bool =
  ## offset is the top-left of b relative to a.
  if offsetX >= a.w or offsetY >= a.h or offsetX <= -b.w or offsetY <= -b.h: return false
  for y in max(0,offsetY)..<min(a.h,offsetY+b.h):
    for x in max(0,offsetX)..<min(a.w,offsetX+b.w):
      if a[x,y] and b[x-offsetX,y-offsetY]: return true

proc newSprite*(position,size: Vec2,color = White,layer = 0,texture: Texture = nil): Sprite =
  ## create a live sprite that borrows its optional texture
  if size.x <= 0 or size.y <= 0: raise newException(FigError,"Sprite size must be positive")
  Sprite(position:position,size:size,color:color,layer:layer,texture:texture,alive:true)
proc bounds*(s: Sprite): Rect =
  ## round outward to cover fractional pixel positions
  let x = floor(s.position.x).int
  let y = floor(s.position.y).int
  rect(x,y,ceil(s.position.x+s.size.x).int-x,ceil(s.position.y+s.size.y).int-y)
proc update*(s: Sprite,dt: float32) =
  ## move living sprites by velocity times elapsed seconds
  if s.alive: s.position = s.position+s.velocity*dt
proc add*(g: var Group,s: Sprite) =
  ## insert a sprite once by identity
  if s == nil: raise newException(FigError,"Cannot add a nil sprite")
  let key = cast[pointer](s)
  if key notin g.members:
    g.members.incl key
    g.items.add s
proc remove*(g: var Group,s: Sprite) =
  ## take a sprite out of the group
  for i in 0..<g.items.len:
    if g.items[i] == s:
      g.items.delete(i)
      g.members.excl cast[pointer](s)
      break
proc len*(g: Group): int =
  ## count stored elements
  g.items.len
iterator sprites*(g: Group): Sprite =
  ## visit members in insertion order
  for s in g.items: yield s
proc update*(g: var Group,dt: float32) =
  ## move living sprites by velocity times elapsed seconds
  var hasDead = false
  for s in g.items:
    s.update(dt)
    if not s.alive: hasDead = true
  if hasDead:
    g.items.keepItIf(it.alive)
    g.members.clear()
    for s in g.items: g.members.incl cast[pointer](s)
proc render*(g: Group,w: Window) =
  ## draw living sprites in layer order
  # sort references only when drawing so insertion order remains stable.
  var ordered = g.items
  ordered.sort(proc(a,b: Sprite): int = cmp(a.layer,b.layer))
  for s in ordered:
    if not s.alive: continue
    if s.texture != nil:
      if not s.texture.belongsTo(w): raise newException(FigError,"Sprite texture belongs to another window or is closed")
      s.texture.blit(s.position.x,s.position.y,s.size.x,s.size.y)
    else:
      rectangle(w,s.color,s.bounds(),true)
proc collides*(a,b: Sprite): bool =
  ## test sprite boxes without rounding their positions
  a.position.x < b.position.x+b.size.x and b.position.x < a.position.x+a.size.x and
    a.position.y < b.position.y+b.size.y and b.position.y < a.position.y+a.size.y
proc circleCollides*(a,b: Sprite): bool =
  ## compare circles inscribed in the two sprite boxes
  let ac = a.position+a.size*0.5
  let bc = b.position+b.size*0.5
  circlesOverlap(ac,min(a.size.x,a.size.y)/2,bc,min(b.size.x,b.size.y)/2)

proc initSpatialIndex*(cellSize = 64): SpatialIndex =
  ## choose the width of each square search cell
  if cellSize <= 0: raise newException(FigError,"Cell size must be positive")
  SpatialIndex(cell:cellSize)
proc cellRange(r: Rect,cell: int): tuple[x0,y0,x1,y1: int] =
  (floor(r.x.float/cell.float).int,floor(r.y.float/cell.float).int,
   floor((r.x.int+r.w.int-1).float/cell.float).int,
   floor((r.y.int+r.h.int-1).float/cell.float).int)
proc rebuild*(idx: var SpatialIndex,g: Group) =
  ## index living sprites again after movement
  if idx.cell <= 0: raise newException(FigError,"Initialize the spatial index first")
  idx.cells.clear()
  for s in g.items:
    if not s.alive: continue
    let r = cellRange(s.bounds(),idx.cell)
    for y in r.y0..r.y1:
      for x in r.x0..r.x1:
        idx.cells.mgetOrPut((x,y),@[]).add s
proc query*(idx: SpatialIndex,area: Rect): seq[Sprite] =
  ## return each overlapping sprite once even if it spans cells
  if idx.cell <= 0 or area.w <= 0 or area.h <= 0: return
  let r = cellRange(area,idx.cell)
  # a wide sprite may turn up in several neighboring cells
  var seen = initHashSet[pointer]()
  for y in r.y0..r.y1:
    for x in r.x0..r.x1:
      for s in idx.cells.getOrDefault((x,y)):
        if cast[pointer](s) notin seen:
          seen.incl cast[pointer](s)
          if overlaps(s.bounds(),area): result.add s
