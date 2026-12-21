## exercise asynchronous window transitions and logical size ownership

import std/[unittest, os]
import fig
from fig/display import windowPtr

const fixture = currentSourcePath().parentDir / "window_fixture.h"
proc sync(w: pointer): bool {.importc: "fig_test_sync", header: fixture.}
proc isFullscreen(w: pointer): bool {.importc: "fig_test_fullscreen", header: fixture.}
when defined(windows):
  proc windowDpi(w: pointer): uint32 {.importc: "fig_test_dpi", header: fixture.}

suite "window transitions":
  test "resize and fullscreen preserve the requested logical canvas":
    initialize()
    try:
      let w = setMode(320,240,"transitions")
      try:
        w.setLogicalSize(160,120)
        w.resize(480,360)
        check sync(w.windowPtr())
        check w.size() == (480,360)
        check w.logicalSize() == (160,120)
        w.setFullscreen(true)
        check sync(w.windowPtr())
        check isFullscreen(w.windowPtr())
        check w.logicalSize() == (160,120)
        w.fill(Black)
        w.flip()
        w.setFullscreen(false)
        check sync(w.windowPtr())
        check not isFullscreen(w.windowPtr())
        check w.logicalSize() == (160,120)
        w.resize(320,240)
        check sync(w.windowPtr())
        check w.size() == (320,240)
        when defined(windows):
          echo "Windows window DPI: ", windowDpi(w.windowPtr())
      finally: w.close()
    finally: shutdown()
