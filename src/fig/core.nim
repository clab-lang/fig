import ./native

type FigError* = object of CatchableError

var active = false
var headlessMode = false
var resources = 0

proc isInitialized*(): bool = active

proc fail*(operation: string) {.noreturn.} =
  raise newException(FigError, operation & ": " & $sdlError())

proc requireInit*() =
  if not active:
    raise newException(FigError, "Fig is not initialized; call initialize() first")

proc requireVideo*() =
  requireInit()
  if headlessMode: raise newException(FigError, "Windows are unavailable in headless mode")

proc retain*() = inc resources
proc release*() = dec resources

proc initialize*(headless = false) =
  ## Initialize video, events and gamepad support. Call on the main thread.
  if active:
    if headless != headlessMode: raise newException(FigError, "Fig already initialized in a different mode")
    return
  setMainReady()
  if not initSDL((if headless: 0'u32 else: initVideo) or initEvents or initGamepad): fail("SDL initialization")
  active = true
  headlessMode = headless

proc shutdown*() =
  ## Release Fig resources before shutting down SDL.
  if not active: return
  if resources != 0:
    raise newException(FigError, "Cannot shut down Fig with " & $resources & " live resources")
  quitSDL()
  active = false

proc backendVersion*(): tuple[major, minor, patch: int] =
  let v = sdlVersion().int
  (v div 1_000_000, (v div 1000) mod 1000, v mod 1000)

type Handle* = object
  p*: pointer
  kind*: cint

proc close*(h: var Handle) =
  if h.p != nil:
    destroy(h.kind, h.p)
    h.p = nil
    release()

proc `=destroy`*(h: Handle) =
  if h.p != nil:
    destroy(h.kind, h.p)
    release()

proc `=copy`*(dest: var Handle, src: Handle) {.error: "Native handles cannot be copied".}

proc own*(p: pointer, kind: cint, operation: string): Handle =
  if p == nil: fail(operation)
  retain()
  result = Handle(p: p, kind: kind)

proc check*(ok: bool, operation: string) =
  if not ok: fail(operation)

proc checked*(h: Handle): pointer =
  if h.p == nil: raise newException(FigError, "Resource is closed")
  h.p
