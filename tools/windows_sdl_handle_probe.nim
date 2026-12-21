## Compare Windows handles across raw SDL and Fig initialization cycles.

when not defined(windows):
  {.error: "This diagnostic requires Windows".}
else:
  import std/os
  import fig/native
  import fig/core

  const fixture = currentSourcePath().parentDir / ".." / "tests" / "resource_metrics.h"
  proc handles(): culong {.importc: "fig_test_handles", header: fixture.}
  proc workingSet(): uint64 {.importc: "fig_test_working_set", header: fixture.}
  {.passL: "-lpsapi".}

  let mode = if paramCount() > 0: paramStr(1) else: "gamepad"
  if mode notin ["none", "events", "gamepad", "video", "fig"]:
    quit("Use none, events, gamepad, video or fig", 2)
  for i in 1..100:
    if mode == "fig":
      initialize(headless=true)
      shutdown()
    else:
      setMainReady()
      let flags = case mode
        of "events": initEvents
        of "gamepad": initGamepad
        of "video": initVideo
        else: 0'u32
      if not initSDL(flags): quit("SDL initialization failed", 1)
      quitSDL()
    if i in [1,10,50,100]:
      echo mode, " cycle=", i, " handles=", handles(), " workingSetBytes=", workingSet()
