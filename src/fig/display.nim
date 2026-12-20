import ./[native, core, colors]
type
  Window* = ref object
    ren, win: Handle
    textures: int
  Surface* = ref object
    h: Handle
    locks: int
  TextureObj = object
    h: Handle
    owner: Window
  Texture* = ref TextureObj

proc close*(t: var TextureObj) =
  if t.h.p != nil:
    t.h.close()
    if t.owner != nil: dec t.owner.textures
  t.owner = nil

proc `=destroy`(t: TextureObj) =
  if t.h.p != nil:
    let h = cast[ptr Handle](unsafeAddr t.h)
    h[].close()
    if t.owner != nil: dec t.owner.textures
  # The compiler destroys managed fields after this hook.
  # The handle is moved out by explicit close in normal use.

proc close*(t: Texture) =
  if t != nil: close(t[])

proc setMode*(w,h: int, title: string, resizable = true, hidden = false,
              fullscreen = false): Window =
  requireVideo()
  if w <= 0 or h <= 0: raise newException(FigError, "Window dimensions must be positive")
  let flags = (if resizable: 1 else: 0) or (if hidden: 2 else: 0) or (if fullscreen: 4 else: 0)
  new(result)
  result.win = own(native.window(w.cint,h.cint,title.cstring,flags.cint),1,"Create window")
  result.ren = own(native.renderer(result.win.p),2,"Create renderer")

proc close*(w: Window) =
  if w == nil: return
  if w.textures != 0: raise newException(FigError, "Close textures before their window")
  w.ren.close()
  w.win.close()

proc rendererPtr*(w: Window): pointer = w.ren.checked()
proc windowPtr*(w: Window): pointer = w.win.checked()
proc id*(w: Window): uint32 = native.windowId(w.windowPtr())
proc setTitle*(w: Window,s: string) = check(native.title(w.windowPtr(),s.cstring),"Set title")
proc resize*(w: Window,x,y: int) =
  if x <= 0 or y <= 0: raise newException(FigError,"Window dimensions must be positive")
  check(native.resize(w.windowPtr(),x.cint,y.cint),"Resize window")
proc setFullscreen*(w: Window,v: bool) = check(native.fullscreen(w.windowPtr(),v),"Set fullscreen")
proc setVisible*(w: Window,v: bool) =
  check((if v: native.show(w.windowPtr()) else: native.hide(w.windowPtr())),"Set visibility")
proc setVsync*(w: Window,v: bool) = check(native.vsync(w.rendererPtr(),(if v: 1 else: 0).cint),"Set VSync")
proc setLogicalSize*(w: Window,x,y: int) =
  if x < 0 or y < 0 or (x == 0) != (y == 0): raise newException(FigError,"Use positive dimensions or (0, 0)")
  check(native.logical(w.rendererPtr(),x.cint,y.cint),"Set logical size")
proc size*(w: Window): tuple[w,h: int] =
  var x,y: cint
  check(native.windowSize(w.windowPtr(),addr x,addr y),"Get window size")
  (x.int,y.int)
proc pixelSize*(w: Window): tuple[w,h: int] =
  var x,y: cint
  check(native.pixelSize(w.windowPtr(),addr x,addr y),"Get pixel size")
  (x.int,y.int)
proc fill*(w: Window,c: Color) =
  let r = w.rendererPtr()
  check(native.drawColor(r,c),"Set draw color")
  check(native.clear(r),"Clear renderer")
proc flip*(w: Window) = check(native.present(w.rendererPtr()),"Present renderer")
proc setClip*(w: Window,r: Rect) =
  var a = r
  check(native.renderClip(w.rendererPtr(),addr a),"Set renderer clip")
proc clearClip*(w: Window) = check(native.renderClip(w.rendererPtr(),nil),"Clear renderer clip")

proc newSurface*(w,h: int): Surface =
  requireInit()
  if w <= 0 or h <= 0: raise newException(FigError,"Surface dimensions must be positive")
  new(result)
  result.h = own(native.surface(w.cint,h.cint),3,"Create surface")
proc close*(s: Surface) =
  if s == nil: return
  if s.locks != 0: raise newException(FigError,"Cannot close a locked surface")
  s.h.close()
proc surfacePtr*(s: Surface): pointer =
  if s == nil: raise newException(FigError,"Surface is nil")
  if s.locks != 0: raise newException(FigError,"Surface is locked")
  s.h.checked()
proc beginAccess*(s: Surface): pointer =
  result = s.surfacePtr()
  inc s.locks
proc endAccess*(s: Surface) = dec s.locks
proc adoptSurface*(p: pointer): Surface =
  new(result)
  result.h = own(p,3,"Create surface")
proc size*(s: Surface): tuple[w,h: int] =
  let p = s.surfacePtr()
  (native.surfaceW(p).int,native.surfaceH(p).int)
proc fill*(s: Surface,c: Color) = check(native.surfaceFill(s.surfacePtr(),c,nil),"Fill surface")
proc fill*(s: Surface,c: Color,r: Rect) =
  var a = r
  check(native.surfaceFill(s.surfacePtr(),c,addr a),"Fill surface")
proc pixel*(s: Surface,x,y: int): Color =
  check(native.readPixel(s.surfacePtr(),x.cint,y.cint,addr result),"Read pixel")
proc setPixel*(s: Surface,x,y: int,c: Color) =
  check(native.writePixel(s.surfacePtr(),x.cint,y.cint,c),"Write pixel")
proc setClip*(s: Surface,r: Rect) =
  var a = r
  check(native.clip(s.surfacePtr(),addr a),"Set surface clip")
proc clearClip*(s: Surface) = check(native.clip(s.surfacePtr(),nil),"Clear surface clip")
proc setAlpha*(s: Surface,a: uint8) = check(native.surfaceAlpha(s.surfacePtr(),a),"Set surface alpha")
proc blit*(src,dst: Surface,x,y: int) =
  var r = rect(x,y,0,0)
  check(native.blit(src.surfacePtr(),nil,dst.surfacePtr(),addr r),"Blit surface")
proc blit*(src,dst: Surface,area: Rect,x,y: int) =
  var a = area
  var b = rect(x,y,0,0)
  check(native.blit(src.surfacePtr(),addr a,dst.surfacePtr(),addr b),"Blit surface")
proc newTexture*(w: Window,s: Surface): Texture =
  let p = native.texture(w.rendererPtr(),s.surfacePtr())
  new(result)
  result.h = own(p,4,"Create texture")
  result.owner = w
  inc w.textures
proc setAlpha*(t: Texture,a: uint8) = check(native.textureAlpha(t.h.checked(),a),"Set texture alpha")
proc setColor*(t: Texture,c: Color) = check(native.textureColor(t.h.checked(),c.r,c.g,c.b),"Set texture color")
proc blit*(t: Texture,x,y,w,h: SomeNumber,angle = 0.0,flip = 0) =
  if t == nil: raise newException(FigError,"Texture is nil")
  let p = t.h.checked()
  check(native.textureDraw(t.owner.rendererPtr(),p,nil,x.cfloat,y.cfloat,w.cfloat,h.cfloat,angle,flip.cint),"Draw texture")

proc belongsTo*(t: Texture,w: Window): bool = t != nil and t.h.p != nil and t.owner == w

proc captureRaw(r: pointer): pointer {.importc: "fig_capture", header: bridge.}
proc capture*(w: Window): Surface =
  ## Read the current render target before presenting. This can be expensive.
  adoptSurface(captureRaw(w.rendererPtr()))

proc getVideoDriver(): cstring {.importc: "SDL_GetCurrentVideoDriver", header: sdl.}
proc getRendererName(r: pointer): cstring {.importc: "SDL_GetRendererName", header: sdl.}
proc videoDriver*(): string =
  requireVideo()
  let p = getVideoDriver()
  if p == nil: "" else: $p
proc rendererName*(w: Window): string =
  let p = getRendererName(w.rendererPtr())
  if p == nil: "" else: $p

proc textureSizeRaw(t: pointer, w, h: ptr cfloat): bool
  {.importc: "SDL_GetTextureSize", header: "<SDL3/SDL.h>".}
proc size*(t: Texture): tuple[w,h: int] =
  ## Return the texture's pixel dimensions.
  if t == nil: raise newException(FigError, "Texture is nil")
  var w,h: cfloat
  check(textureSizeRaw(t.h.checked(), addr w, addr h), "Get texture size")
  (w.int,h.int)
