import ./native

type FigError* = object of CatchableError

var active = false
var resources = 0

proc fail*(operation: string) {.noreturn.} =
  raise newException(FigError, operation & ": " & $sdlError())

proc requireInit*() =
  if not active:
    raise newException(FigError, "Fig is not initialized; call initialize() first")

proc retain*() = inc resources
proc release*() = dec resources

proc initialize*() =
  ## Initialize video, events and gamepad support. Call on the main thread.
  if active: return
  setMainReady()
  if not initSDL(initVideo or initEvents or initGamepad): fail("SDL initialization")
  active = true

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
