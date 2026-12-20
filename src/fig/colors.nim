## share colors and pixel coordinates across drawing modules

import ./native
export native.Color, native.Rect, native.Point

func rgb*(r,g,b: uint8, a: uint8 = 255): Color =
  ## make a color from byte channels
  Color(r:r,g:g,b:b,a:a)
const
  Black* = Color(r:0,g:0,b:0,a:255)
  White* = Color(r:255,g:255,b:255,a:255)
  Red* = Color(r:255,g:0,b:0,a:255)
  Green* = Color(r:0,g:255,b:0,a:255)
  Blue* = Color(r:0,g:0,b:255,a:255)
  Transparent* = Color(r:0,g:0,b:0,a:0)

func rect*(x,y,w,h: int): Rect =
  ## build a box from its top left corner and dimensions
  Rect(x:x.cint,y:y.cint,w:w.cint,h:h.cint)
func point*(x,y: SomeNumber): Point {.inline.} =
  ## store two coordinates as single precision numbers
  Point(x:x.cfloat,y:y.cfloat)
