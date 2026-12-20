## track the sdl session and guard native resources against double release

import ./native

type FigError* = object of CatchableError

var active = false
var headlessMode = false
var resources = 0

proc isInitialized*(): bool =
  ## check whether a session is open
  active

proc fail*(operation: string) {.noreturn.} =
  ## include the last sdl error in a fig exception
  raise newException(FigError, operation & ": " & $sdlError())

proc requireInit*() =
  ## reject calls outside a session
  if not active:
    raise newException(FigError, "Fig is not initialized; call initialize() first")

proc requireVideo*() =
  ## reject window operations in headless sessions
  requireInit()
  if headlessMode: raise newException(FigError, "Windows are unavailable in headless mode")

proc retain*() =
  ## count a live resource so shutdown waits for its release
  inc resources
proc release*() =
  ## remove one resource from the shutdown count
  dec resources

proc initialize*(headless = false) =
  ## initialize video, events and gamepad support. call on the main thread.
  if active:
    if headless != headlessMode: raise newException(FigError, "Fig already initialized in a different mode")
    return
  setMainReady()
  if not initSDL((if headless: 0'u32 else: initVideo) or initEvents or initGamepad): fail("SDL initialization")
  active = true
  headlessMode = headless

proc shutdown*() =
  ## release fig resources before shutting down SDL.
  if not active: return
  if resources != 0:
    raise newException(FigError, "Cannot shut down Fig with " & $resources & " live resources")
  quitSDL()
  active = false

proc backendVersion*(): tuple[major, minor, patch: int] =
  ## read the linked sdl version as three numbers
  let v = sdlVersion().int
  (v div 1_000_000, (v div 1000) mod 1000, v mod 1000)

type Handle* = object
  p*: pointer
  kind*: cint

proc close*(h: var Handle) =
  ## destroy the native object once and remove it from the live count
  if h.p != nil:
    destroy(h.kind, h.p)
    h.p = nil
    release()

proc `=destroy`*(h: Handle) =
  ## free the native object if explicit close was skipped
  if h.p != nil:
    destroy(h.kind, h.p)
    release()

proc `=copy`*(dest: var Handle, src: Handle) {.error: "Native handles cannot be copied".}

proc own*(p: pointer, kind: cint, operation: string): Handle =
  ## take responsibility for a native pointer and reject failed creation
  if p == nil: fail(operation)
  retain()
  result = Handle(p: p, kind: kind)

proc check*(ok: bool, operation: string) =
  ## turn a failed sdl call into an exception
  if not ok: fail(operation)

proc checked*(h: Handle): pointer =
  ## borrow the pointer only while its owner is open
  if h.p == nil: raise newException(FigError, "Resource is closed")
  h.p
