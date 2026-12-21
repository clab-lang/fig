## own windows, renderers, textures and host pixel surfaces

import ./[native, core, colors]
type
  Window* = ref object
    ren, win: Handle
    textures: int
    density: float32
    logicalSize: bool
  Surface* = ref object
    h: Handle
    locks: int
  TextureObj = object
    h: Handle
    owner: Window
  Texture* = ref TextureObj

proc close*(t: var TextureObj) =
  ## drop the texture and update its window’s live texture count
  if t.h.p != nil:
    t.h.close()
    if t.owner != nil: dec t.owner.textures
  t.owner = nil

proc `=destroy`(t: TextureObj) =
  if t.h.p != nil:
    let h = cast[ptr Handle](unsafeAddr t.h)
    h[].close()
    if t.owner != nil: dec t.owner.textures
  # the compiler destroys managed fields after this hook.
  # the handle is moved out by explicit close in normal use.

proc close*(t: Texture) =
  ## free this texture before closing the window that created it
  if t != nil: close(t[])

proc updateDensity(w: Window) =
  if w.logicalSize: return
  let density = native.pixelDensity(w.win.p)
  if density <= 0: fail("Get window pixel density")
  if density != w.density:
    check(native.renderScale(w.ren.p,density,density),"Set window render scale")
    w.density = density

proc setMode*(w,h: int, title: string, resizable = true, hidden = false,
              fullscreen = false): Window =
  ## open a window and its renderer together
  requireVideo()
  if w <= 0 or h <= 0: raise newException(FigError, "Window dimensions must be positive")
  let flags = (if resizable: 1 else: 0) or (if hidden: 2 else: 0) or (if fullscreen: 4 else: 0)
  new(result)
  result.win = own(native.window(w.cint,h.cint,title.cstring,flags.cint),1,"Create window")
  result.ren = own(native.renderer(result.win.p),2,"Create renderer")
  result.updateDensity()

proc close*(w: Window) =
  ## close the renderer before its window after all textures are gone
  if w == nil: return
  if w.textures != 0: raise newException(FigError, "Close textures before their window")
  w.ren.close()
  w.win.close()

proc rendererPtr*(w: Window): pointer =
  ## borrow the renderer owned by this window
  w.ren.checked()
proc windowPtr*(w: Window): pointer =
  ## borrow the window handle until close
  w.win.checked()
proc id*(w: Window): uint32 =
  ## get the number used to match events to this window
  native.windowId(w.windowPtr())
proc setTitle*(w: Window,s: string) =
  ## change the window caption
  check(native.title(w.windowPtr(),s.cstring),"Set title")
proc resize*(w: Window,x,y: int) =
  ## request new window dimensions
  if x <= 0 or y <= 0: raise newException(FigError,"Window dimensions must be positive")
  check(native.resize(w.windowPtr(),x.cint,y.cint),"Resize window")
proc setFullscreen*(w: Window,v: bool) =
  ## enter or leave fullscreen mode
  check(native.fullscreen(w.windowPtr(),v),"Set fullscreen")
proc setVisible*(w: Window,v: bool) =
  ## show or hide the window
  check((if v: native.show(w.windowPtr()) else: native.hide(w.windowPtr())),"Set visibility")
proc setVsync*(w: Window,v: bool) =
  ## ask the renderer to wait for display refresh
  check(native.vsync(w.rendererPtr(),(if v: 1 else: 0).cint),"Set VSync")
proc setLogicalSize*(w: Window,x,y: int) =
  ## draw in a fixed coordinate system as the window changes size
  if x < 0 or y < 0 or (x == 0) != (y == 0): raise newException(FigError,"Use positive dimensions or (0, 0)")
  check(native.logical(w.rendererPtr(),x.cint,y.cint),"Set logical size")
  w.logicalSize = x != 0
  if w.logicalSize:
    check(native.renderScale(w.rendererPtr(),1,1),"Set logical render scale")
  else:
    w.density = 0
    w.updateDensity()

proc renderPosition*(w: Window, position: Point): Point =
  ## convert a window-coordinate point to the current renderer coordinates
  check(native.fromWindow(w.rendererPtr(),position.x,position.y,addr result.x,addr result.y),
        "Convert window coordinates")
proc windowPosition*(w: Window, position: Point): Point =
  ## convert a renderer-coordinate point to window coordinates
  check(native.toWindow(w.rendererPtr(),position.x,position.y,addr result.x,addr result.y),
        "Convert render coordinates")
proc size*(w: Window): tuple[w,h: int] =
  ## read width and height
  var x,y: cint
  check(native.windowSize(w.windowPtr(),addr x,addr y),"Get window size")
  (x.int,y.int)
proc pixelSize*(w: Window): tuple[w,h: int] =
  ## read the drawable size in physical pixels
  var x,y: cint
  check(native.pixelSize(w.windowPtr(),addr x,addr y),"Get pixel size")
  (x.int,y.int)
proc fill*(w: Window,c: Color) =
  ## paint the target with one color
  let r = w.rendererPtr()
  check(native.drawColor(r,c),"Set draw color")
  check(native.clear(r),"Clear renderer")
proc flip*(w: Window) =
  ## present the completed frame
  w.updateDensity()
  check(native.present(w.rendererPtr()),"Present renderer")
proc setClip*(w: Window,r: Rect) =
  ## restrict drawing to this rectangle
  var a = r
  check(native.renderClip(w.rendererPtr(),addr a),"Set renderer clip")
proc clearClip*(w: Window) =
  ## remove the drawing limit
  check(native.renderClip(w.rendererPtr(),nil),"Clear renderer clip")

proc newSurface*(w,h: int): Surface =
  ## allocate a pixel image in host memory
  requireInit()
  if w <= 0 or h <= 0: raise newException(FigError,"Surface dimensions must be positive")
  new(result)
  result.h = own(native.surface(w.cint,h.cint),3,"Create surface")
proc close*(s: Surface) =
  ## free the pixel storage after all pixel views have ended
  if s == nil: return
  if s.locks != 0: raise newException(FigError,"Cannot close a locked surface")
  s.h.close()
proc surfacePtr*(s: Surface): pointer =
  ## borrow the underlying surface
  if s == nil: raise newException(FigError,"Surface is nil")
  if s.locks != 0: raise newException(FigError,"Surface is locked")
  s.h.checked()
proc beginAccess*(s: Surface): pointer =
  ## keep the surface alive during pixel access
  result = s.surfacePtr()
  inc s.locks
proc endAccess*(s: Surface) =
  ## release one pixel access guard
  dec s.locks
proc adoptSurface*(p: pointer): Surface =
  ## take ownership of a surface returned by sdl
  new(result)
  result.h = own(p,3,"Create surface")
proc size*(s: Surface): tuple[w,h: int] =
  ## read width and height
  let p = s.surfacePtr()
  (native.surfaceW(p).int,native.surfaceH(p).int)
proc fill*(s: Surface,c: Color) =
  ## paint the target with one color
  check(native.surfaceFill(s.surfacePtr(),c,nil),"Fill surface")
proc fill*(s: Surface,c: Color,r: Rect) =
  ## paint the target with one color
  var a = r
  check(native.surfaceFill(s.surfacePtr(),c,addr a),"Fill surface")
proc pixel*(s: Surface,x,y: int): Color =
  ## read one pixel as a color
  check(native.readPixel(s.surfacePtr(),x.cint,y.cint,addr result),"Read pixel")
proc setPixel*(s: Surface,x,y: int,c: Color) =
  ## replace one pixel
  check(native.writePixel(s.surfacePtr(),x.cint,y.cint,c),"Write pixel")
proc setClip*(s: Surface,r: Rect) =
  ## restrict drawing to this rectangle
  var a = r
  check(native.clip(s.surfacePtr(),addr a),"Set surface clip")
proc clearClip*(s: Surface) =
  ## remove the drawing limit
  check(native.clip(s.surfacePtr(),nil),"Clear surface clip")
proc setAlpha*(s: Surface,a: uint8) =
  ## adjust opacity for future copies
  check(native.surfaceAlpha(s.surfacePtr(),a),"Set surface alpha")
proc blit*(src,dst: Surface,x,y: int) =
  ## copy pixels to the destination at the requested position
  var r = rect(x,y,0,0)
  check(native.blit(src.surfacePtr(),nil,dst.surfacePtr(),addr r),"Blit surface")
proc blit*(src,dst: Surface,area: Rect,x,y: int) =
  ## copy pixels to the destination at the requested position
  var a = area
  var b = rect(x,y,0,0)
  check(native.blit(src.surfacePtr(),addr a,dst.surfacePtr(),addr b),"Blit surface")
proc adoptTexture*(w: Window,p: pointer): Texture =
  ## count a native texture against its renderer until close
  new(result)
  result.h = own(p,4,"Create texture")
  result.owner = w
  inc w.textures
proc newTexture*(w: Window,s: Surface): Texture =
  ## upload once and reuse the texture on the same window
  w.adoptTexture(native.texture(w.rendererPtr(),s.surfacePtr()))

proc backendWindow*(width,height: int, title: string, factory: proc(win: pointer): pointer {.closure.}): Window =
  ## let an extension attach its renderer before exposing the window
  requireVideo()
  if width <= 0 or height <= 0 or width > high(cint).int or height > high(cint).int:
    raise newException(FigError,"Invalid window size")
  new(result)
  result.win = own(native.window(width.cint,height.cint,title.cstring,1),1,"Create window")
  try: result.ren = own(factory(result.win.p),2,"Create backend renderer")
  except:
    result.win.close()
    raise
  result.updateDensity()

proc setAlpha*(t: Texture,a: uint8) =
  ## adjust opacity for future copies
  check(native.textureAlpha(t.h.checked(),a),"Set texture alpha")
proc setColor*(t: Texture,c: Color) =
  ## tint subsequent draws by multiplying color channels
  check(native.textureColor(t.h.checked(),c.r,c.g,c.b),"Set texture color")
proc blit*(t: Texture,x,y,w,h: SomeNumber,angle = 0.0,flip = 0) =
  ## copy pixels to the destination at the requested position
  if t == nil: raise newException(FigError,"Texture is nil")
  let p = t.h.checked()
  check(native.textureDraw(t.owner.rendererPtr(),p,nil,x.cfloat,y.cfloat,w.cfloat,h.cfloat,angle,flip.cint),"Draw texture")

proc belongsTo*(t: Texture,w: Window): bool =
  ## check that the texture is still open on this window
  t != nil and t.h.p != nil and t.owner == w

proc captureRaw(r: pointer): pointer {.importc: "fig_capture", header: bridge.}
proc capture*(w: Window): Surface =
  ## read the current render target before presenting. this can be expensive.
  adoptSurface(captureRaw(w.rendererPtr()))

proc getVideoDriver(): cstring {.importc: "SDL_GetCurrentVideoDriver", header: sdl.}
proc getRendererName(r: pointer): cstring {.importc: "SDL_GetRendererName", header: sdl.}
proc videoDriver*(): string =
  ## read the active window system name
  requireVideo()
  let p = getVideoDriver()
  if p == nil: "" else: $p
proc rendererName*(w: Window): string =
  ## read the drawing backend selected for this window
  let p = getRendererName(w.rendererPtr())
  if p == nil: "" else: $p

proc textureSizeRaw(t: pointer, w, h: ptr cfloat): bool
  {.importc: "SDL_GetTextureSize", header: "<SDL3/SDL.h>".}
proc size*(t: Texture): tuple[w,h: int] =
  ## return the texture's pixel dimensions.
  if t == nil: raise newException(FigError, "Texture is nil")
  var w,h: cfloat
  check(textureSizeRaw(t.h.checked(), addr w, addr h), "Get texture size")
  (w.int,h.int)
