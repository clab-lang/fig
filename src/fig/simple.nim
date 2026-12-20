## managed, immediate-mode conveniences over the fig core.
import std/[tables, math, os]
import ./[core, colors, display, events, geometry, draw, images, timing, media,
           camera]

const bundledFont = staticRead(currentSourcePath().parentDir / "assets" / "NotoSans-Regular.ttf")

type
  SimpleMouse* = object
    position*, delta*: Vec2
  Bindings* = object
    left*, right*, up*, down*: Key
  FigImage* = ref object
    texture: Texture
    w, h: int
    tint: Color
    alpha: uint8
  FigSound* = ref object
    sound: Sound
  FigFont* = ref object
    font: Font
    id: int
  FontKey = tuple[path: string, size: float, bundled: bool]
  TextKey = tuple[font: int, text: string, color: uint32]
  TextEntry = object
    texture: Texture
    w, h: int
  SimpleContext = object
    window: Window
    input: Input
    mouse: SimpleMouse
    camera: Camera
    clock: FrameClock
    running: bool
    logicalWidth, logicalHeight: int
    delta: float64
    images: Table[string, FigImage]
    sounds: Table[string, FigSound]
    fonts: Table[FontKey, FigFont]
    nextFontId: int
    texts: Table[TextKey, TextEntry]
    voices: seq[Voice]
    clip: Rect
    clipping: bool
    cleanup: seq[proc() {.closure.}]

const
  WASD* = Bindings(left: keyA, right: keyD, up: keyW, down: keyS)
  Arrows* = Bindings(left: keyLeft, right: keyRight, up: keyUpArrow, down: keyDownArrow)
  Left* = mouseLeft
  Middle* = mouseMiddle
  Right* = mouseRight

proc movement*(pad: Gamepad, deadzone = 0.15'f32, normalize = true): Vec2 =
  ## read the left stick. values inside the radial dead zone become zero.
  if not (deadzone >= 0 and deadzone < 1):
    raise newException(ValueError, "Dead zone must be in [0, 1)")
  let v = vec2(pad.padAxis(leftX), pad.padAxis(leftY))
  let magnitude = v.length
  if magnitude <= deadzone: return vec2(0, 0)
  if normalize and magnitude > 1: return v / magnitude
  v

func x*(m: SimpleMouse): float32 =
  ## read the horizontal mouse coordinate
  m.position.x
func y*(m: SimpleMouse): float32 =
  ## read the vertical mouse coordinate
  m.position.y

proc movement*(input: Input, bindings: Bindings, normalize = true): Vec2 =
  ## turn bound keys into a direction and optionally normalize it
  let v = vec2(ord(input.held(bindings.right))-ord(input.held(bindings.left)),
               ord(input.held(bindings.down))-ord(input.held(bindings.up)))
  if normalize: v.normalized else: v

proc close*(image: FigImage) =
  ## drop the cached texture so the next lookup reloads the image
  if image != nil and image.texture != nil:
    image.texture.close()
    image.texture = nil
proc close*(sound: FigSound) =
  ## release the cached audio so the next lookup reloads the file
  if sound != nil and sound.sound != nil:
    sound.sound.close()
    sound.sound = nil
proc close*(font: FigFont) =
  ## close the cached font so the next lookup opens it again
  if font != nil and font.font != nil:
    font.font.close()
    font.font = nil

proc beginSimpleFrame(ctx: var SimpleContext) =
  # keep drawing units equal to window points on retina and after resizing
  let size = ctx.window.size()
  if size.w > 0 and size.h > 0 and
      (size.w != ctx.logicalWidth or size.h != ctx.logicalHeight):
    ctx.window.setLogicalSize(size.w, size.h)
    ctx.logicalWidth = size.w
    ctx.logicalHeight = size.h
  ctx.delta = ctx.clock.tick()
  ctx.input.beginFrame()
  ctx.mouse.delta = vec2(0, 0)
  var event: Event
  while pollEvent(event):
    ctx.input.update(event)
    if event.kind == mouseMove:
      ctx.mouse.delta = ctx.mouse.delta + event.motion
      ctx.mouse.position = event.position
    elif event.kind in {mouseDown, mouseUp}:
      ctx.mouse.position = event.position
  if ctx.input.quitRequested: ctx.running = false
  var i = 0
  while i < ctx.voices.len:
    if ctx.voices[i].finished:
      ctx.voices[i].close()
      ctx.voices.delete(i)
    else:
      inc i

proc clearTextCache(ctx: var SimpleContext) =
  for entry in ctx.texts.values: entry.texture.close()
  ctx.texts.clear()

proc closeSimple(ctx: var SimpleContext) =
  var cleanupError: ref CatchableError
  for cleanup in ctx.cleanup:
    try: cleanup()
    except CatchableError as e:
      if cleanupError == nil: cleanupError = e
  ctx.cleanup.setLen(0)
  ctx.clearTextCache()
  for voice in ctx.voices: voice.close()
  for image in ctx.images.values: image.close()
  for sound in ctx.sounds.values: sound.close()
  for font in ctx.fonts.values: font.close()
  ctx.voices.setLen(0)
  ctx.images.clear()
  ctx.sounds.clear()
  ctx.fonts.clear()
  if ctx.window != nil: ctx.window.close()
  if cleanupError != nil: raise cleanupError

template gameWithBackend*(openWindow, finishBackend: untyped, fpsLimit: float, body: untyped) =
  ## share input and cleanup across renderers while keeping device lifetime inside sdl
  block:
    if isInitialized():
      raise newException(FigError, "game owns Fig initialization; close the existing session first")
    initialize()
    try:
      var figCtx {.inject.}: SimpleContext
      figCtx.camera = initCamera()
      figCtx.clock = initClock(fpsLimit)
      figCtx.window = openWindow
      mixin figAutoUi, Ui
      when declared(figAutoUi):
        var defaultControls: Ui
      figCtx.running = true
      try:
        let initialSize = figCtx.window.size()
        figCtx.window.setLogicalSize(initialSize.w, initialSize.h)
        figCtx.logicalWidth = initialSize.w
        figCtx.logicalHeight = initialSize.h
        while figCtx.running:
          beginSimpleFrame(figCtx)
          if not figCtx.running: break
          let dt {.inject.} = figCtx.delta
          let fps {.inject.} = figCtx.clock.fps
          let figSize = (w: figCtx.logicalWidth, h: figCtx.logicalHeight)
          let width {.inject.} = figSize.w
          let height {.inject.} = figSize.h
          let mouse {.inject.} = figCtx.mouse
          let window {.inject.} = figCtx.window
          let renderer {.inject.} = figCtx.window.rendererPtr()
          template input: untyped {.inject.} = figCtx.input
          when declared(figAutoUi):
            figAutoUi(defaultControls, window, input, body)
          else:
            body
          figCtx.window.flip()
      finally:
        closeSimple(figCtx)
    finally:
      try: finishBackend
      finally: shutdown()

template gameWithFps*(windowWidth, windowHeight: int, title: string, fpsLimit: float, body: untyped) =
  ## zero FPS means unlimited. context names exist only inside the body.
  gameWithBackend(setMode(windowWidth,windowHeight,title), (discard), fpsLimit, body)

template game*(windowWidth, windowHeight: int, title: string, body: untyped) =
  ## run a managed window loop at 60 FPS.
  gameWithFps(windowWidth, windowHeight, title, 60.0, body)

template background*(color: Color) =
  ## clear the frame to a single color
  mixin figCtx
  figCtx.window.fill(color)

template held*(key: Key): bool =
  ## check whether this key is down
  mixin figCtx
  figCtx.input.held(key)
template pressed*(key: Key): bool =
  ## check whether this key went down this frame
  mixin figCtx
  figCtx.input.pressed(key)
template released*(key: Key): bool =
  ## check whether this key went up this frame
  mixin figCtx
  figCtx.input.released(key)
template clicked*(button: MouseButton): bool =
  ## check for a mouse press this frame
  mixin figCtx
  figCtx.input.mousePressed(button.ord)
template mouseHeld*(button: MouseButton): bool =
  ## check whether this mouse button is down
  mixin figCtx
  figCtx.input.mouseHeld(button.ord)
template mouseReleased*(button: MouseButton): bool =
  ## check whether this mouse button went up this frame
  mixin figCtx
  figCtx.input.mouseReleased(button.ord)
template movement*(bindings: Bindings, normalize = true): Vec2 =
  ## turn bound keys into a direction and optionally normalize it
  mixin figCtx
  movement(figCtx.input, bindings, normalize)
template stopGame*() =
  ## request an end to the game loop
  mixin figCtx
  figCtx.running = false

proc screenPoint(ctx: SimpleContext, p: Vec2): Vec2 =
  if ctx.camera.zoom == 1 and ctx.camera.position.x == 0 and ctx.camera.position.y == 0: p
  else: ctx.camera.worldToScreen(p)
proc screenRect(ctx: SimpleContext, x, y, w, h: float32): Rect =
  let p = ctx.screenPoint(vec2(x, y))
  rect(round(p.x).int, round(p.y).int, round(w*ctx.camera.zoom).int,
       round(h*ctx.camera.zoom).int)
proc simpleLine(ctx: SimpleContext, a, b: Vec2, color: Color, thickness: int) =
  draw.line(ctx.window, color, ctx.screenPoint(a), ctx.screenPoint(b),
            max(1, round(thickness.float32*ctx.camera.zoom).int))
proc simpleRect(ctx: SimpleContext, x, y, w, h: float32, color: Color,
                filled: bool, thickness, radius: int) =
  let r = ctx.screenRect(x, y, w, h)
  let t = max(1, round(thickness.float32*ctx.camera.zoom).int)
  if radius > 0:
    draw.roundedRectangle(ctx.window, color, r, round(radius.float32*ctx.camera.zoom).int, filled, t)
  else:
    draw.rectangle(ctx.window, color, r, filled, t)
proc simpleEllipse(ctx: SimpleContext, p: Vec2, rx, ry: float32, color: Color,
                   filled: bool, thickness: int) =
  draw.ellipse(ctx.window, color, ctx.screenPoint(p),
    round(rx*ctx.camera.zoom).int, round(ry*ctx.camera.zoom).int, filled,
    max(1, round(thickness.float32*ctx.camera.zoom).int))

template line*(x1,y1,x2,y2: SomeNumber, color: Color, thickness = 1) =
  ## connect two endpoints with the requested thickness
  mixin figCtx
  simpleLine(figCtx, vec2(x1,y1), vec2(x2,y2), color, thickness)
template line*(a,b: Vec2, color: Color, thickness = 1) =
  ## connect two endpoints with the requested thickness
  mixin figCtx
  simpleLine(figCtx, a, b, color, thickness)
template rectangle*(x,y,w,h: SomeNumber, color: Color, filled = true, thickness = 1) =
  ## draw a box from its top left corner
  mixin figCtx
  simpleRect(figCtx, x.float32,y.float32,w.float32,h.float32,color,filled,thickness,0)
proc simpleRectValue(ctx: SimpleContext, r: Rect, color: Color, filled: bool, thickness: int) =
  if ctx.camera.zoom == 1 and ctx.camera.position.x == 0 and ctx.camera.position.y == 0:
    draw.rectangle(ctx.window,color,r,filled,thickness)
  else:
    simpleRect(ctx,r.x.float32,r.y.float32,r.w.float32,r.h.float32,color,filled,thickness,0)
template rectangle*(r: Rect, color: Color, filled = true, thickness = 1) =
  ## draw a box from its top left corner
  mixin figCtx
  simpleRectValue(figCtx,r,color,filled,thickness)
template roundedRectangle*(x,y,w,h: SomeNumber, radius: int, color: Color,
                           filled = true, thickness = 1) =
  ## round the corners of a box
  mixin figCtx
  simpleRect(figCtx,x.float32,y.float32,w.float32,h.float32,color,filled,thickness,radius)
template circle*(x,y,r: SomeNumber, color: Color, filled = true, thickness = 1) =
  ## draw around a center using one radius
  mixin figCtx
  simpleEllipse(figCtx,vec2(x,y),r.float32,r.float32,color,filled,thickness)
template circle*(center: Vec2, radius: SomeNumber, color: Color, filled = true, thickness = 1) =
  ## draw around a center using one radius
  mixin figCtx
  simpleEllipse(figCtx,center,radius.float32,radius.float32,color,filled,thickness)
template ellipse*(x,y,rx,ry: SomeNumber, color: Color, filled = true, thickness = 1) =
  ## draw around a center using separate horizontal and vertical radii
  mixin figCtx
  simpleEllipse(figCtx,vec2(x,y),rx.float32,ry.float32,color,filled,thickness)

proc simplePolygon(ctx: SimpleContext, points: openArray[Vec2], color: Color, filled: bool) =
  var transformed = newSeq[Vec2](points.len)
  for i, p in points: transformed[i] = ctx.screenPoint(p)
  draw.polygon(ctx.window,color,transformed,filled)
template polygon*(points: openArray[Vec2], color: Color, filled = true) =
  ## connect the vertices and optionally fill the interior
  mixin figCtx
  simplePolygon(figCtx,points,color,filled)

proc simpleRectangles(ctx: SimpleContext, items: openArray[Rect], color: Color) =
  if ctx.camera.position == vec2(0,0) and ctx.camera.zoom == 1:
    rectangles(ctx.window,color,items)
  else:
    var transformed = newSeq[Rect](items.len)
    for i,r in items:
      transformed[i] = ctx.screenRect(r.x.float32,r.y.float32,r.w.float32,r.h.float32)
    rectangles(ctx.window,color,transformed)
template batchRectangles*(items: openArray[Rect], color: Color) =
  ## draw a collection of boxes with one color
  mixin figCtx
  simpleRectangles(figCtx,items,color)

template withCamera*(viewCamera: Camera, body: untyped) =
  ## apply this view until the block ends
  mixin figCtx
  block:
    let figPreviousCamera = figCtx.camera
    let figNextCamera = viewCamera
    discard figNextCamera.screenToWorld(vec2(0,0)) # validate before changing state.
    figCtx.camera = figNextCamera
    try: body
    finally: figCtx.camera = figPreviousCamera

template screenSpace*(body: untyped) =
  ## temporarily draw without camera movement or zoom
  mixin figCtx
  block:
    let figPreviousCamera = figCtx.camera
    figCtx.camera = initCamera()
    try: body
    finally: figCtx.camera = figPreviousCamera

template worldMouse*(camera: Camera): Vec2 =
  ## convert the pointer to world coordinates
  mixin figCtx
  camera.screenToWorld(figCtx.mouse.position)

template withClip*(area: Rect, body: untyped) =
  ## clip in screen coordinates, restoring any enclosing clip on exit.
  mixin figCtx
  block:
    let figOldClip = figCtx.clip
    let figHadClip = figCtx.clipping
    let figNewClip = if figHadClip: intersection(figOldClip, area) else: area
    figCtx.window.setClip(figNewClip)
    figCtx.clip = figNewClip
    figCtx.clipping = true
    try: body
    finally:
      if figHadClip: figCtx.window.setClip(figOldClip)
      else: figCtx.window.clearClip()
      figCtx.clip = figOldClip
      figCtx.clipping = figHadClip

proc loadGameImage(ctx: var SimpleContext, path: string): FigImage =
  let surface = loadImage(path)
  try:
    let dimensions = surface.size()
    let texture = ctx.window.newTexture(surface)
    result = FigImage(texture: texture, w: dimensions.w, h: dimensions.h, tint: White, alpha: 255)
    ctx.images[path] = result
  finally:
    surface.close()

proc simpleImage(ctx: var SimpleContext, path: string): FigImage {.inline.} =
  # keep the cache hit small and leave file work outside the frame loop
  let cached = ctx.images.getOrDefault(path)
  if cached != nil and cached.texture != nil: return cached
  loadGameImage(ctx,path)

proc simpleSound(ctx: var SimpleContext, path: string): FigSound =
  let cached = ctx.sounds.getOrDefault(path)
  if cached != nil and cached.sound != nil: return cached
  result = FigSound(sound: loadSound(path))
  ctx.sounds[path] = result

proc simpleFont(ctx: var SimpleContext, path: string, size: float, bundled: bool): FigFont =
  let key: FontKey = (path, size, bundled)
  let cached = ctx.fonts.getOrDefault(key)
  if cached != nil and cached.font != nil: return cached
  let f = if bundled: loadFontData(bundledFont, size) else: loadFont(path, size)
  inc ctx.nextFontId
  result = FigFont(font: f, id: ctx.nextFontId)
  ctx.fonts[key] = result

template image*(path: string): FigImage =
  ## load or reuse an image from the game cache
  mixin figCtx
  simpleImage(figCtx, path)
template sound*(path: string): FigSound =
  ## load or reuse a sound from the game cache
  mixin figCtx
  simpleSound(figCtx, path)
template font*(path: string, size = 20.0): FigFont =
  ## reuse a font by path and size
  mixin figCtx
  simpleFont(figCtx, path, size, false)
template defaultFont*(size = 20.0): FigFont =
  ## get the bundled font at the requested size
  mixin figCtx
  simpleFont(figCtx, "", size, true)

proc size*(image: FigImage): tuple[w,h: int] =
  ## read width and height
  if image == nil or image.texture == nil:
    raise newException(FigError, "Image is closed; load it again with image(path)")
  (image.w, image.h)

proc simpleDraw(ctx: SimpleContext, image: FigImage, position: Vec2, scale, rotation: float,
                tint: Color, opacity: uint8) =
  if image == nil or image.texture == nil:
    raise newException(FigError, "Image is closed; load it again with image(path)")
  if not (scale > 0) or classify(scale) in {fcNan, fcInf, fcNegInf}:
    raise newException(ValueError, "Image scale must be finite and positive")
  let p = ctx.screenPoint(position)
  if image.tint != tint:
    image.texture.setColor(tint)
    image.tint = tint
  let alpha = uint8((tint.a.int * opacity.int) div 255)
  if image.alpha != alpha:
    image.texture.setAlpha(alpha)
    image.alpha = alpha
  image.texture.blit(p.x, p.y, image.w.float * scale * ctx.camera.zoom.float,
                     image.h.float * scale * ctx.camera.zoom.float, rotation)

template draw*(image: FigImage, position: Vec2, scale = 1.0, rotation = 0.0,
               tint = White, opacity = 255'u8) =
  ## place an image with scale and rotation
  mixin figCtx
  simpleDraw(figCtx,image,position,scale,rotation,tint,opacity)

proc simplePlay(ctx: var SimpleContext, sound: FigSound, volume: float, loops: int): Voice {.discardable.} =
  if sound == nil or sound.sound == nil:
    raise newException(FigError, "Sound is closed; load it again with sound(path)")
  result = sound.sound.play(loops,volume)
  ctx.voices.add(result)

template play*(sound: FigSound, volume = 1.0, loops = 0): untyped =
  ## start playback and return a voice for controlling it
  mixin figCtx
  simplePlay(figCtx,sound,volume,loops)

proc simpleText(ctx: var SimpleContext, message: string, x,y: float32, color: Color,
                selected: FigFont, size: float, align: TextAlign) =
  if message.len == 0: return
  let f = if selected == nil: simpleFont(ctx,"",size,true) else: selected
  if f.font == nil:
    raise newException(FigError, "Font is closed; load it again with font(path)")
  let packed = (color.r.uint32 shl 24) or (color.g.uint32 shl 16) or
               (color.b.uint32 shl 8) or color.a.uint32
  let key: TextKey = (f.id, message, packed)
  var entry = ctx.texts.getOrDefault(key)
  if entry.texture == nil:
    if ctx.texts.len >= 256: ctx.clearTextCache()
    let surface = f.font.renderText(message, color)
    try:
      let dimensions = surface.size()
      entry = TextEntry(texture:ctx.window.newTexture(surface),
                        w:dimensions.w, h:dimensions.h)
      ctx.texts[key] = entry
    finally:
      surface.close()
  let p = ctx.screenPoint(vec2(x,y))
  let w = entry.w.float32 * ctx.camera.zoom
  let h = entry.h.float32 * ctx.camera.zoom
  let dx = case align
    of left: p.x
    of center: p.x-w/2
    of right: p.x-w
  entry.texture.blit(dx,p.y,w,h)

template text*(message: string, x,y: SomeNumber, color: Color = White,
               font: FigFont = nil, size = 20.0, align = left) =
  ## draw a message using the game text cache
  mixin figCtx
  simpleText(figCtx,message,x.float32,y.float32,color,font,size,align)

template clearTextCache*() =
  ## free cached text textures before the next draw
  mixin figCtx
  clearTextCache(figCtx)

proc debugBox*(window: Window, area: Rect, color = Green) =
  ## outline a rectangle for inspection
  draw.rectangle(window,color,area,false)

template debugBox*(area: Rect, color = Green) =
  ## outline a rectangle for inspection
  rectangle(area,color,false)

template debugOverlay*(objects = -1) =
  ## show frame statistics during play
  mixin figCtx
  screenSpace:
    text("FPS: " & $figCtx.clock.fps.int & "  Frame: " &
         $(figCtx.delta*1000).int & " ms" &
         (if objects >= 0: "  Objects: " & $objects else: ""), 8, 8, White)

template debugGrid*(spacing = 32, color = Green) =
  ## draw guide lines at regular intervals
  mixin figCtx
  if spacing <= 0: raise newException(ValueError, "Grid spacing must be positive")
  screenSpace:
    for figX in countup(0, figCtx.window.size().w, spacing):
      line(figX,0,figX,figCtx.window.size().h,color)
    for figY in countup(0, figCtx.window.size().h, spacing):
      line(0,figY,figCtx.window.size().w,figY,color)

proc elapsedMilliseconds*(startSeconds: float64): float64 =
  ## measure milliseconds since a timestamp in seconds
  (seconds()-startSeconds)*1000

template rectangle*(position, dimensions: Vec2, color: Color, filled = true, thickness = 1) =
  ## draw a box from its top left corner
  mixin figCtx
  simpleRect(figCtx,position.x,position.y,dimensions.x,dimensions.y,color,filled,thickness,0)

template roundedRectangle*(r: Rect, radius: int, color: Color, filled = true, thickness = 1) =
  ## round the corners of a box
  mixin figCtx
  simpleRect(figCtx,r.x.float32,r.y.float32,r.w.float32,r.h.float32,color,filled,thickness,radius)

template ellipse*(center: Vec2, rx,ry: SomeNumber, color: Color, filled = true, thickness = 1) =
  ## draw around a center using separate horizontal and vertical radii
  mixin figCtx
  simpleEllipse(figCtx,center,rx.float32,ry.float32,color,filled,thickness)

proc simpleDrawTexture(ctx: SimpleContext, texture: Texture, position: Vec2,
                       scale, rotation: float, tint: Color, opacity: uint8) =
  if texture == nil or not texture.belongsTo(ctx.window):
    raise newException(FigError, "Texture must be open and belong to the game window")
  if not (scale > 0) or classify(scale) in {fcNan, fcInf, fcNegInf}:
    raise newException(ValueError, "Texture scale must be finite and positive")
  let dimensions = texture.size()
  let p = ctx.screenPoint(position)
  texture.setColor(tint)
  texture.setAlpha(uint8((tint.a.int * opacity.int) div 255))
  texture.blit(p.x,p.y,dimensions.w.float*scale*ctx.camera.zoom.float,
               dimensions.h.float*scale*ctx.camera.zoom.float,rotation)

template draw*(texture: Texture, position: Vec2, scale = 1.0, rotation = 0.0,
               tint = White, opacity = 255'u8) =
  ## place an image with scale and rotation
  mixin figCtx
  simpleDrawTexture(figCtx,texture,position,scale,rotation,tint,opacity)

template onGameClose*(callback: untyped) =
  ## register an owning application's cleanup before the window closes.
  mixin figCtx
  figCtx.cleanup.add(callback)
