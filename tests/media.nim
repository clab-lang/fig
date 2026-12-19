import std/[unittest, os]
import fig
initialize(headless=true)
suite "media":
  test "font measurement and rendering":
    let f = loadFont("examples/assets/NotoSans-Regular.ttf",20)
    let sz = f.measure("Hello κόσμε")
    check sz.w > 0
    check sz.h > 0
    let s = f.renderText("Hello κόσμε",White)
    check s.size().w > 0
    withPixels(s,p):
      discard p[0,0]
    s.close()
    f.close()
  test "audio channels and voice control":
    let s = tone(440,0.05)
    var mixer = initMixer(1)
    let voice = mixer.play(s,loops = -1,volume = 0.5)
    expect FigError: discard mixer.play(s)
    voice.pause()
    voice.setVolume(0.25)
    voice.resume()
    voice.stop()
    check voice.finished()
    mixer.update()
    mixer.close()
    s.close()
  test "missing font":
    expect FigError: discard loadFont("missing.ttf",12)
shutdown()
