## Exercise a Windows display-mode change in a disposable test environment.

when not defined(windows):
  {.error: "This diagnostic requires Windows".}
else:
  import std/os
  import fig
  const fixture = currentSourcePath().parentDir / "windows_display_modes.h"
  proc changeMode(): cint {.importc: "fig_test_change_mode", header: fixture.}
  proc restoreMode(): cint {.importc: "fig_test_restore_mode", header: fixture.}
  initialize()
  try:
    let w = setMode(320,240,"display mode probe")
    try:
      w.setLogicalSize(160,120)
      let mode = changeMode()
      try:
        if mode > 0:
          echo "changed resolution=", mode div 10000, "x", mode mod 10000
          sleep(500)
          w.fill(Black)
          w.flip()
          doAssert w.logicalSize() == (160,120)
        else:
          echo "display mode change unavailable, status=", mode
      finally:
        echo "restore status=", restoreMode()
    finally: w.close()
  finally: shutdown()
