## Visible macOS compatibility exercise. Run from the repository root.
import std/[os, monotimes, times, strutils, math]
import fig
import fig/ui
import fig/media

const root = currentSourcePath().parentDir.parentDir
var controls = initUi()
var position = vec2(380, 280)
var elapsed = 0.0
var frames = 0
var history = newSeq[float](120)
var speed = 2.0
var volume = 0.3
var paused = false
var caption = "Fig desktop"
var amount = 1.0
var selection = 0
let choices = ["Red", "Green", "Blue"]
var voice: Voice
var started = getMonoTime()
var lastSample = started
var sampleFrames = 0
let duration = if paramCount() > 0: parseFloat(paramStr(1)) else: 0.0

game(900,600,"Fig macOS desktop validation"):
  if frames == 0:
    echo "Desktop window started"
  elapsed += dt
  inc frames
  inc sampleFrames
  history[frames mod history.len] = dt*1000
  if not paused and not controls.keyboardCaptured():
    position += (movement(WASD)+movement(Arrows))*speed*70*dt
  position.x = clamp(position.x, 20'f32, max(21,width-20).float32)
  position.y = clamp(position.y, 20'f32, max(21,height-20).float32)
  background rgb(20,28,44)
  rectangle(20,20,100,55,Red)
  rectangle(135,20,100,55,Green,filled=false,thickness=3)
  circle(65,120,28,Blue)
  circle(145,120,28,White,filled=false,thickness=2)
  line(20,165,230,185,Green,thickness=3)
  circle(position,18,[Red,Green,Blue][selection])
  draw(image(root / "examples/simple/assets/checker.png"),vec2(250+sin(elapsed)*40,75),
       scale=5,rotation=elapsed*30,opacity=150)
  circle(mouse.position,5,White,filled=false)
  text("WASD / arrows move | F fullscreen | Esc exit",20,205)
  text("FPS " & $fps.int & "  wheel " & $input.wheel.y,20,235)
  if pressed(keyF) and not controls.keyboardCaptured():
    window.setFullscreen(true)
  if pressed(keyEscape) and not controls.keyboardCaptured():
    window.setFullscreen(false)
    stopGame()
  uiFrame(controls,window,input):
    panel("Desktop controls",rect(530,10,350,565)):
      discard slider("Speed",speed,0,5)
      discard slider("Volume",volume,0,1)
      if voice != nil: voice.setVolume(volume)
      discard checkbox("Pause movement",paused)
      discard textField("Caption",caption)
      discard numericInput("Amount",amount,0,10)
      discard dropdown("Color",selection,choices)
      if button("Play loop"):
        if voice != nil: voice.close()
        voice = play(sound(root / "examples/simple/assets/tone.wav"),volume=volume,loops= -1)
      if button("Stop audio"):
        if voice != nil:
          voice.stop()
          voice.close()
          voice = nil
      performanceGraph("Frame time (ms)",history)
  let now = getMonoTime()
  if (now-lastSample).inSeconds >= 5:
    echo "sample seconds=", (now-started).inMilliseconds.float/1000,
         " fps=", sampleFrames.float / ((now-lastSample).inMilliseconds.float/1000)
    lastSample = now
    sampleFrames = 0
  if duration > 0 and (now-started).inMilliseconds.float/1000 >= duration:
    if voice != nil: voice.close()
    stopGame()
