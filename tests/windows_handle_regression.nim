## Detect Windows handle growth across complete Fig sessions.

when defined(windows):
  import std/[os, unittest]
  import fig
  const fixture = currentSourcePath().parentDir / "resource_metrics.h"
  proc handles(): culong {.importc: "fig_test_handles", header: fixture.}
  {.passL: "-lpsapi".}

  suite "Windows SDL handle lifetime":
    test "repeated Fig sessions do not retain OS handles":
      for i in 0..<5:
        initialize(headless=true)
        shutdown()
      let before = handles()
      check before > 0
      for i in 0..<50:
        initialize(headless=true)
        shutdown()
      let after = handles()
      echo "handles before=", before, " after=", after
      check after <= before
