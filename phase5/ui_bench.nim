## Measure full UI frames with presentation synchronization disabled.
import std/[os, strutils, json]
import fig
import fig/ui

const support = currentSourcePath().parentDir.parentDir / "phase2/bench_support.h"
proc peakRss(): clong {.importc: "fig_peak_rss", header: support.}

let count = if paramCount() > 0: parseInt(paramStr(1)) else: 100
var controls = initUi()
var samples: seq[float]
var frame = 0
var backend = ""
gameWithFps(640,480,"Fig UI benchmark",0):
  if frame == 0:
    window.setVsync(false)
    backend = window.rendererName()
  if frame >= 30: samples.add(dt*1000)
  background Black
  uiFrame(controls,window,input):
    for i in 0..<count:
      at(rect((i mod 10)*64,((i div 10) mod 16)*30,62,28))
      discard button("Button")
  inc frame
  if frame >= 151: stopGame()
echo $(%*{"mode":"ui","n":count,"backend":backend,"samples_ms":samples,"peak_kib":peakRss().int})
