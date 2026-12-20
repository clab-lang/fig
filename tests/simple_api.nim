## check fig simple

import std/[unittest, os, math]
import fig
import fig/[core, native]

proc testKey(code, down: cint): bool {.importc: "fig_test_key", header: bridge.}

suite "Fig Simple":
  test "camera conversion and validation":
    var camera = initCamera(vec2(20, -10), 2)
    check camera.worldToScreen(vec2(25, 0)) == vec2(10, 20)
    check camera.screenToWorld(vec2(10, 20)) == vec2(25, 0)
    camera.reset()
    check camera.worldToScreen(vec2(5, 7)) == vec2(5, 7)
    expect ValueError: discard initCamera(zoom = 0)
    camera.zoom = -1
    expect ValueError: discard camera.worldToScreen(vec2(0,0))

  test "seeded math and mapping":
    var a = initRandom(42)
    var b = initRandom(42)
    for i in 0..<100:
      check a.randomPosition(100, 200) == b.randomPosition(100, 200)
      let direction = a.randomDirection()
      discard b.randomDirection()
      check abs(direction.length - 1) < 0.0001
    check mapRange(5, 0, 10, 0, 100) == 50
    check abs(direction(angle(vec2(0, 1))).y - 1) < 0.0001
    check abs(degrees(radians(90)) - 90) < 0.0001
    expect ValueError: discard mapRange(1, 0, 0, 0, 1)
    expect ValueError: discard a.randomValue(2, 1)

  test "unpaced simulation and pause":
    var sum = 0.0
    simulate(hz=100, steps=10):
      check tick >= 0 and tick < 10
      sum += dt
    check abs(sum - 0.1) < 0.000001
    expect ValueError:
      simulate(hz = 60, steps = -1): discard
    var sim = initSimulation(10)
    sim.pause()
    check sim.advance(0.1) == 0
    check sim.step()
    check sim.tickCount == 1
    sim.resume()
    check sim.advance(0.25) == 2
    check abs(sim.alpha - 0.5) < 0.000001
    check sim.tickCount == 3

  test "managed input, drawing and cleanup":
    var frames = 0
    gameWithFps(64, 64, "Simple test", 0):
      check width == 64 and height == 64
      check dt >= 0
      check renderer != nil
      background Black
      circle(10, 10, 4, Red)
      rectangle(rect(1, 2, 3, 4), Blue)
      line(vec2(0,0),vec2(3,3),White)
      ellipse(20,20,3,2,Green)
      roundedRectangle(2,2,12,12,3,White)
      polygon([vec2(0,0),vec2(5,0),vec2(2,5)], Green)
      batchRectangles([rect(1,1,2,2)], White)
      withCamera(initCamera(vec2(10,10), 2)):
        check worldMouse(initCamera()) == mouse.position
        screenSpace:
          circle(1,1,1,White)
      withClip(rect(0,0,20,20)):
        withClip(rect(5,5,20,20)):
          rectangle(0,0,10,10,Red)
      if frames == 0: check testKey(26, 1)
      if frames == 1:
        check held(keyW)
        check pressed(keyW)
        check movement(WASD) == vec2(0,-1)
        check movement(Arrows) == vec2(0,0)
        check input.held(keyW)
        check testKey(26, 0)
      if frames == 2:
        check released(keyW)
        stopGame()
      inc frames
    check frames == 3
    check not isInitialized()

  test "managed assets and text cache":
    initialize(headless=true)
    let surface = newSurface(4,4)
    surface.fill(Red)
    surface.saveImage(".build/simple-test.png")
    surface.close()
    shutdown()
    defer: removeFile(".build/simple-test.png")
    gameWithFps(64,64,"Assets",0):
      let a = image(".build/simple-test.png")
      check a == image(".build/simple-test.png")
      check a.size == (4,4)
      draw(a, vec2(0,0), scale=2, rotation=10, tint=Blue, opacity=128)
      a.close()
      let b = image(".build/simple-test.png")
      check b != a
      let f = defaultFont(18)
      check f == defaultFont(18)
      text("Hello",2,2,White,font=f)
      text("Hello",2,2,White,font=f)
      clearTextCache()
      f.close()
      text("Reloaded",2,2,White,size=18)
      stopGame()
    check not isInitialized()

  test "exception and nested ownership":
    expect ValueError:
      gameWithFps(32,32,"Exception",0):
        raise newException(ValueError, "intentional")
    check not isInitialized()
    initialize(headless=true)
    try:
      expect FigError:
        gameWithFps(32,32,"Nested",0): discard
      check isInitialized()
    finally:
      shutdown()

  test "font data is copied and malformed fonts fail":
    initialize(headless=true)
    try:
      var bytes = readFile("src/fig/assets/NotoSans-Regular.ttf")
      let f = loadFontData(bytes, 16)
      bytes.setLen(0)
      check f.measure("Hello").w > 0
      f.close()
      expect FigError: discard loadFontData("", 16)
      expect FigError: discard loadFontData("not a font", 16)
    finally:
      shutdown()

  test "managed sound and borrowed texture":
    gameWithFps(64, 64, "Audio", 0.0):
      let s = sound("examples/simple/assets/tone.wav")
      check s == sound("examples/simple/assets/tone.wav")
      let voice = play(s, volume=0.1)
      voice.pause()
      voice.resume()
      voice.stop()
      let surface = newSurface(4,4)
      surface.fill(Red)
      let texture = window.newTexture(surface)
      check texture.size == (4,4)
      draw(texture, vec2(0,0))
      texture.close()
      surface.close()
      stopGame()
    check not isInitialized()

  test "managed resources close when the frame raises":
    expect ValueError:
      gameWithFps(64, 64, "Cleanup", 0.0):
        text("Cached", 0, 0)
        discard image("examples/simple/assets/checker.png")
        raise newException(ValueError, "intentional")
    check not isInitialized()
    expect FigError:
      gameWithFps(0, 64, "Invalid", 0.0): discard
    check not isInitialized()

  test "default game exposes contextual names":
    var frames = 0
    game(64, 48, "Default"):
      check width == 64 and height == 48
      check dt >= 0
      background Black
      circle(mouse.position, 2, Red)
      if pressed(keyEscape): stopGame()
      inc frames
      stopGame()
    check frames == 1
    check not isInitialized()

  test "debug tools and clipping":
    gameWithFps(64, 64, "Debug", 0):
      background Black
      debugGrid(spacing=16)
      debugBox(rect(1,1,10,10))
      debugOverlay(objects=3)
      withClip(rect(0,0,8,8)):
        withClip(rect(4,4,8,8)):
          circle(5,5,3,Red)
      stopGame()
    check elapsedMilliseconds(seconds()) >= 0

  test "mouse transitions and camera coordinates":
    const headerPath = currentSourcePath().parentDir.parentDir / "phase2/test_events.h"
    proc motion(id: uint32, x,y,dx,dy: cfloat): bool
      {.importc:"fig_test_motion", header:headerPath.}
    proc button(id: uint32, down: bool): bool
      {.importc:"fig_test_button", header:headerPath.}
    var frame = 0
    let camera = initCamera(vec2(10, 5), 2)
    gameWithFps(64, 64, "Mouse", 0):
      if frame == 0:
        check motion(window.id(), 12, 20, 3, 4)
        check button(window.id(), true)
      elif frame == 1:
        check mouse.position == vec2(12,20)
        check mouse.delta == vec2(3,4)
        check clicked(Left)
        check mouseHeld(Left)
        check worldMouse(camera) == vec2(16,15)
        check button(window.id(), false)
      elif frame == 2:
        check mouseReleased(Left)
        check not mouseHeld(Left)
        check mouse.delta == vec2(0,0)
        stopGame()
      inc frame
    check frame == 3

  test "camera and clip rendering readback":
    gameWithFps(64, 64, "Readback", 0):
      background Black
      try:
        withCamera(initCamera(vec2(10,10), 2)):
          rectangle(10,10,5,5,Red)
          screenSpace:
            rectangle(20,20,4,4,Blue)
          raise newException(ValueError, "restore camera")
      except ValueError: discard
      withClip(rect(30,30,2,2)):
        rectangle(28,28,8,8,Green)
      rectangle(40,40,4,4,White)
      let pixels = window.capture()
      try:
        check pixels.pixel(5,5) == Red
        check pixels.pixel(21,21) == Blue
        check pixels.pixel(30,30) == Green
        check pixels.pixel(29,29) == Black
        check pixels.pixel(41,41) == White
      finally:
        pixels.close()
      stopGame()
