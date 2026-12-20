## combine controls and graphs in a single panel

import fig
import fig/ui

var controls = initUi()
var speed = 2.0
var paused = false
var color = Blue
var position = vec2(400, 300)
var history = newSeq[float](120)
var frame = 0
var expanded = true

game(800,600,"Fig UI showcase"):
  if not paused and not controls.keyboardCaptured():
    position += movement(WASD) * speed * 70 * dt
  background Black
  circle(position, 25, color)
  history[frame mod history.len] = dt * 1000
  inc frame
  uiFrame(controls,window,input):
    panel("Controls",rect(10,10,250,440)):
      discard slider("Speed",speed,0,10)
      discard checkbox("Paused",paused)
      if button("Reset"): position = vec2(400,300)
      tooltip("Return to the center")
      collapsible("Color",expanded):
        discard colorPicker("Tint",color)
    at(rect(275,10,300,120))
    performanceGraph("Frame time (ms)",history)
  if pressed(keyEscape): stopGame()
