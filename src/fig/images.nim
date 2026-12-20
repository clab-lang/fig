## load, save and transform images in host memory

import std/[math, os]
import ./[native, core, colors, display]
{.compile: "image_bridge.c".}
when defined(posix):
  {.passL: "-lm".}
const pixelsHeader = "pixels.h"
proc loadRaw(path: cstring): pointer {.importc: "fig_load_image", cdecl.}
proc saveRaw(p: pointer,path: cstring,format,quality: cint): bool {.importc: "fig_save_image", cdecl.}
proc lockRaw(p: pointer,pitch: ptr cint): pointer {.importc: "fig_lock", header: pixelsHeader.}
proc unlockRaw(p: pointer) {.importc: "fig_unlock", header: pixelsHeader.}
proc scaleRaw(s,d: pointer,smooth: cint): bool {.importc: "fig_scaled", header: pixelsHeader.}
proc modRaw(s: pointer,r,g,b: uint8): bool {.importc: "fig_mod", header: pixelsHeader.}

type
  ImageFormat* = enum png, jpeg, bmp
  PixelView* = object
    data: pointer
    stride, w, h: int

proc loadImage*(path: string): Surface =
  ## decode a file into an owned surface
  requireInit()
  adoptSurface(loadRaw(path.cstring))
proc saveImage*(s: Surface,path: string,format = png,quality = 90) =
  ## write surface pixels to disk
  if quality notin 1..100: raise newException(FigError,"JPEG quality must be 1..100")
  check(saveRaw(s.surfacePtr(),path.cstring,format.ord.cint,quality.cint),"Save image")
proc `[]`*(v: PixelView,x,y: int): Color =
  ## read the value at a pixel coordinate
  if x notin 0..<v.w or y notin 0..<v.h: raise newException(IndexDefect,"Pixel outside view")
  cast[ptr UncheckedArray[Color]](cast[uint](v.data)+uint(y*v.stride))[x]
proc `[]=`*(v: var PixelView,x,y: int,c: Color) =
  ## change the value at a pixel coordinate
  if x notin 0..<v.w or y notin 0..<v.h: raise newException(IndexDefect,"Pixel outside view")
  cast[ptr UncheckedArray[Color]](cast[uint](v.data)+uint(y*v.stride))[x] = c

template withPixels*(s: Surface,view: untyped,body: untyped) =
  ## the view is valid only inside this block. do not retain or copy it.
  block:
    let lockedSurface = s
    let dimensions = lockedSurface.size()
    let surfaceHandle = lockedSurface.beginAccess()
    var pitch: cint
    let data = lockRaw(surfaceHandle,addr pitch)
    if data == nil:
      lockedSurface.endAccess()
      fail("Lock surface")
    try:
      var view {.inject.} = PixelView(data:data,stride:pitch.int,w:dimensions.w,h:dimensions.h)
      body
    finally:
      unlockRaw(surfaceHandle)
      lockedSurface.endAccess()

proc crop*(s: Surface,area: Rect): Surface =
  ## copy a rectangular region into a new image
  let sz = s.size()
  if area.x < 0 or area.y < 0 or area.w <= 0 or area.h <= 0 or
      area.x.int+area.w.int > sz.w or area.y.int+area.h.int > sz.h:
    raise newException(FigError,"Crop must be inside the surface")
  result = newSurface(area.w.int,area.h.int)
  # copy pixels directly so source blend settings do not affect the result.
  withPixels(s,src):
    withPixels(result,dst):
      for y in 0..<area.h.int:
        for x in 0..<area.w.int:
          dst[x,y] = src[x+area.x.int,y+area.y.int]

proc scaled*(s: Surface,w,h: int,smooth = false): Surface =
  ## resample the image at a new size
  result = newSurface(w,h)
  check(scaleRaw(s.surfacePtr(),result.surfacePtr(),(if smooth: 1 else: 0).cint),"Scale surface")

proc flipped*(s: Surface,horizontal = false,vertical = false): Surface =
  ## mirror the image along the selected axes
  let sz = s.size()
  result = newSurface(sz.w,sz.h)
  withPixels(s,src):
    withPixels(result,dst):
      for y in 0..<sz.h:
        for x in 0..<sz.w:
          dst[x,y] = src[(if horizontal: sz.w-1-x else: x),(if vertical: sz.h-1-y else: y)]

proc rotated*(s: Surface,degrees: float): Surface =
  ## rotate clockwise about the center using nearest-neighbor sampling.
  let sz = s.size()
  let a = degrees*PI/180
  let c = cos(a)
  let sn = sin(a)
  let w = max(1,ceil(abs(sz.w.float*c)+abs(sz.h.float*sn)-1e-9).int)
  let h = max(1,ceil(abs(sz.w.float*sn)+abs(sz.h.float*c)-1e-9).int)
  result = newSurface(w,h)
  result.fill(Transparent)
  withPixels(s,src):
    withPixels(result,dst):
      for y in 0..<h:
        for x in 0..<w:
          let dx = x.float-(w-1).float/2
          let dy = y.float-(h-1).float/2
          let sx = round(c*dx+sn*dy+(sz.w-1).float/2).int
          let sy = round(-sn*dx+c*dy+(sz.h-1).float/2).int
          if sx in 0..<sz.w and sy in 0..<sz.h: dst[x,y] = src[sx,sy]

proc setColor*(s: Surface,c: Color) =
  ## tint subsequent draws by multiplying color channels
  check(modRaw(s.surfacePtr(),c.r,c.g,c.b),"Set surface color modulation")
