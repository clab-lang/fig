## check media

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
  test "WAV loading and playback completion":
    proc le(value,bytes: int): string =
      for i in 0..<bytes: result.add char((value shr (8*i)) and 255)
    proc repeatZero(n: int): string = newString(n)
    let samples = 441
    let bytes = samples*2
    let wav = "RIFF" & le(36+bytes,4) & "WAVEfmt " & le(16,4) &
      le(1,2) & le(1,2) & le(44100,4) & le(88200,4) & le(2,2) & le(16,2) &
      "data" & le(bytes,4) & repeatZero(bytes)
    let path = ".build/media-test.wav"
    writeFile(path,wav)
    defer: removeFile(path)
    let s = loadSound(path)
    let v = s.play()
    for attempt in 0..<100:
      if v.finished(): break
      sleep(20)
    check v.finished()
    v.close()
    var music: MusicPlayer
    music.playMusic(s)
    music.pause()
    music.resume()
    music.setVolume(0.5)
    music.stop()
    s.close()
  test "missing font":
    expect FigError: discard loadFont("missing.ttf",12)
shutdown()
