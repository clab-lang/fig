## repeat full SDL sessions, windows and audio voices on Windows

when defined(windows):
  import std/[unittest, os]
  import fig
  import fig/core
  const fixture = currentSourcePath().parentDir / "resource_metrics.h"
  proc handles(): culong {.importc: "fig_test_handles", header: fixture.}
  proc workingSet(): uint64 {.importc: "fig_test_working_set", header: fixture.}
  {.passL: "-lpsapi".}

  suite "Windows lifecycle":
    test "repeated sessions release windows, textures and voices":
      for i in 0..<50:
        initialize()
        try:
          let w = setMode(64,64,"lifecycle",hidden=true)
          try:
            let s = newSurface(4,4)
            try:
              let t = w.newTexture(s)
              t.blit(0,0,4,4)
              t.close()
            finally: s.close()
            let sound = tone(440,0.01)
            try:
              let voice = sound.play()
              voice.stop()
              voice.close()
            finally: sound.close()
          finally: w.close()
        finally: shutdown()
        if i in [0,9,24,49]:
          echo "cycle=", i+1, " handles=", handles(), " workingSetBytes=", workingSet()
      check not isInitialized()
