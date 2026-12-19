# Public callable signatures

Generated from the exported source declarations. Overloads are listed separately. See the module source for behavior and the API audit for ownership.

## src/fig/colors.nim

- `func rgb*(r,g,b: uint8, a: uint8 = 255): Color`
- `func rect*(x,y,w,h: int): Rect`
- `func point*(x,y: SomeNumber): Point`
## src/fig/core.nim

- `proc initialize*(headless = false)`
- `proc shutdown*()`
- `proc backendVersion*(): tuple[major, minor, patch: int]`
## src/fig/display.nim

- `proc close*(t: Texture)`
- `proc setMode*(w,h: int, title: string, resizable = true, hidden = false, fullscreen = false): Window`
- `proc close*(w: Window)`
- `proc id*(w: Window): uint32`
- `proc setTitle*(w: Window,s: string)`
- `proc resize*(w: Window,x,y: int)`
- `proc setFullscreen*(w: Window,v: bool)`
- `proc setVisible*(w: Window,v: bool)`
- `proc setVsync*(w: Window,v: bool)`
- `proc setLogicalSize*(w: Window,x,y: int)`
- `proc size*(w: Window): tuple[w,h: int]`
- `proc pixelSize*(w: Window): tuple[w,h: int]`
- `proc fill*(w: Window,c: Color)`
- `proc flip*(w: Window)`
- `proc setClip*(w: Window,r: Rect)`
- `proc clearClip*(w: Window)`
- `proc newSurface*(w,h: int): Surface`
- `proc close*(s: Surface)`
- `proc size*(s: Surface): tuple[w,h: int]`
- `proc fill*(s: Surface,c: Color)`
- `proc fill*(s: Surface,c: Color,r: Rect)`
- `proc pixel*(s: Surface,x,y: int): Color`
- `proc setPixel*(s: Surface,x,y: int,c: Color)`
- `proc setClip*(s: Surface,r: Rect)`
- `proc clearClip*(s: Surface)`
- `proc setAlpha*(s: Surface,a: uint8)`
- `proc blit*(src,dst: Surface,x,y: int)`
- `proc blit*(src,dst: Surface,area: Rect,x,y: int)`
- `proc newTexture*(w: Window,s: Surface): Texture`
- `proc setAlpha*(t: Texture,a: uint8)`
- `proc setColor*(t: Texture,c: Color)`
- `proc blit*(t: Texture,x,y,w,h: SomeNumber,angle = 0.0,flip = 0)`
- `proc capture*(w: Window): Surface`
- `proc videoDriver*(): string`
- `proc rendererName*(w: Window): string`
## src/fig/draw.nim

- `proc rectangle*[T: Target](t: T,c: Color,r: Rect,filled = false,thickness = 1)`
- `proc line*[T: Target](t: T,c: Color,a,b: Point,thickness = 1)`
- `proc polyline*[T: Target](t: T,c: Color,points: openArray[Point],thickness = 1,closed = false)`
- `proc polygon*[T: Target](t: T,c: Color,points: openArray[Point],filled = true)`
- `proc ellipse*[T: Target](t: T,c: Color,center: Point,rx,ry: int,filled = false,thickness = 1)`
- `proc circle*[T: Target](t: T,c: Color,center: Point,radius: int,filled = false,thickness = 1)`
- `proc roundedRectangle*[T: Target](t: T,c: Color,r: Rect,radius: int,filled = false,thickness = 1)`
- `proc rectangles*(t: Window,c: Color,items: openArray[Rect])`
## src/fig/events.nim

- `proc close*(p: Gamepad)`
- `proc gamepads*(): seq[uint32]`
- `proc openGamepad*(id: uint32): Gamepad`
- `proc startTextInput*(w: Window)`
- `proc stopTextInput*(w: Window)`
- `proc newEventType*(): EventType`
- `proc post*(t: EventType,code: int,window = 0'u32)`
- `proc pollEvent*(e: var Event): bool`
- `proc waitEvent*(e: var Event,timeoutMs = -1): bool`
- `proc beginFrame*(i: var Input)`
- `proc update*(i: var Input,e: Event)`
- `proc held*(i: Input,k: Key): bool`
- `proc pressed*(i: Input,k: Key): bool`
- `proc released*(i: Input,k: Key): bool`
- `proc mouseHeld*(i: Input,button: int): bool`
- `proc mousePressed*(i: Input,button: int): bool`
- `proc mouseReleased*(i: Input,button: int): bool`
- `proc `==`*(a,b: Key): bool {.borrow.}`
- `proc key*(e: Event): Key`
- `proc padAxis*(p: Gamepad,axis: GamepadAxis): float32`
- `proc padButton*(p: Gamepad,button: GamepadButton): bool`
- `proc axis*(e: Event): GamepadAxis`
- `proc button*(e: Event): GamepadButton`
## src/fig/geometry.nim

- `func vec2*(x,y: SomeNumber): Vec2`
- `func `+`*(a,b: Vec2): Vec2`
- `func `-`*(a,b: Vec2): Vec2`
- `func `*`*(a: Vec2,k: SomeNumber): Vec2`
- `func `/`*(a: Vec2,k: SomeNumber): Vec2`
- `func dot*(a,b: Vec2): float32`
- `func length*(a: Vec2): float32`
- `func distance*(a,b: Vec2): float32`
- `func normalized*(a: Vec2): Vec2`
- `func rotated*(a: Vec2,radians: float32): Vec2`
- `func lerp*(a,b: Vec2,t: float32): Vec2`
- `func contains*(r: Rect,p: Vec2): bool`
- `func overlaps*(a,b: Rect): bool`
- `func intersection*(a,b: Rect): Rect`
- `func circlesOverlap*(a: Vec2,ar: float32,b: Vec2,br: float32): bool`
## src/fig/images.nim

- `proc loadImage*(path: string): Surface`
- `proc saveImage*(s: Surface,path: string,format = png,quality = 90)`
- `proc `[]`*(v: PixelView,x,y: int): Color`
- `proc `[]=`*(v: var PixelView,x,y: int,c: Color)`
- `template withPixels*(s: Surface,view: untyped,body: untyped)`
- `proc crop*(s: Surface,area: Rect): Surface`
- `proc scaled*(s: Surface,w,h: int,smooth = false): Surface`
- `proc flipped*(s: Surface,horizontal = false,vertical = false): Surface`
- `proc rotated*(s: Surface,degrees: float): Surface`
- `proc setColor*(s: Surface,c: Color)`
## src/fig/media.nim

- `proc close*(s: Sound)`
- `proc close*(v: Voice)`
- `proc close*(f: Font)`
- `proc loadSound*(path: string): Sound`
- `proc tone*(frequency,seconds: float): Sound`
- `proc play*(s: Sound,loops = 0,volume = 1.0): Voice`
- `proc pause*(v: Voice)`
- `proc resume*(v: Voice)`
- `proc stop*(v: Voice)`
- `proc finished*(v: Voice): bool`
- `proc setVolume*(v: Voice,volume: float)`
- `proc initMixer*(channels = 16): Mixer`
- `proc update*(m: var Mixer)`
- `proc play*(m: var Mixer,s: Sound,loops = 0,volume = 1.0): Voice`
- `proc close*(m: var Mixer)`
- `proc loadFont*(path: string,size: float): Font`
- `proc measure*(f: Font,text: string): tuple[w,h: int]`
- `proc renderText*(f: Font,text: string,c: Color): Surface`
- `proc drawText*(w: Window,f: Font,text: string,c: Color,x,y: float,align = left)`
- `proc playMusic*(p: var MusicPlayer,s: Sound,loops = -1,volume = 1.0)`
- `proc pause*(p: MusicPlayer)`
- `proc resume*(p: MusicPlayer)`
- `proc setVolume*(p: MusicPlayer,volume: float)`
- `proc stop*(p: var MusicPlayer)`
## src/fig/sprites.nim

- `proc newMask*(w,h: int): Mask`
- `proc `[]`*(m: Mask,x,y: int): bool`
- `proc `[]=`*(m: var Mask,x,y: int,v: bool)`
- `proc maskFromSurface*(s: Surface,threshold: uint8 = 127): Mask`
- `proc maskOverlap*(a,b: Mask,offsetX,offsetY: int): bool`
- `proc newSprite*(position,size: Vec2,color = White,layer = 0,texture: Texture = nil): Sprite`
- `proc bounds*(s: Sprite): Rect`
- `proc update*(s: Sprite,dt: float32)`
- `proc add*(g: var Group,s: Sprite)`
- `proc remove*(g: var Group,s: Sprite)`
- `proc len*(g: Group): int`
- `iterator sprites*(g: Group): Sprite`
- `proc update*(g: var Group,dt: float32)`
- `proc render*(g: Group,w: Window)`
- `proc collides*(a,b: Sprite): bool`
- `proc circleCollides*(a,b: Sprite): bool`
- `proc initSpatialIndex*(cellSize = 64): SpatialIndex`
- `proc rebuild*(idx: var SpatialIndex,g: Group)`
- `proc query*(idx: SpatialIndex,area: Rect): seq[Sprite]`
## src/fig/timing.nim

- `proc seconds*(): float64`
- `proc initClock*(fps = 0.0): FrameClock`
- `proc tick*(clock: var FrameClock): float64`
- `proc initFixedStep*(hz = 60.0,maxSteps = 8): FixedStep`
- `proc advance*(f: var FixedStep,dt: float64): int`
- `proc alpha*(f: FixedStep): float64`
- `proc schedule*(t: var Timers,delay: float64,repeat = false): int`
- `proc cancel*(t: var Timers,id: int)`
- `proc advance*(t: var Timers,dt: float64): seq[int]`
