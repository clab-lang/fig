## time completed effect passes at different resolutions

import std/[monotimes, os, strutils, json]
import fig/gpu
import fig/shaders

proc now(): float = getMonoTime().ticks.float64 / 1e9
proc main() =
  let w = parseInt(paramStr(1))
  let h = parseInt(paramStr(2))
  let d = initGpu()
  defer: d.close()
  let effects = d.initEffects()
  defer: effects.close()
  let gradient = d.loadGraphicsPipeline("phase3/shaders/fullscreen.vert.spv",
                                       "phase3/shaders/gradient.frag.spv")
  defer: gradient.close()
  let a = d.renderTarget(w,h)
  let b = d.renderTarget(w,h)
  defer: a.close()
  defer: b.close()
  let init = d.beginBatch()
  init.renderPass(gradient,a,[],nil,[],3)
  let first = init.submit()
  first.wait()
  first.close()
  for kind in [identity,grayscale,tint,pixelate,wave,blur,glow,vignette,noise]:
    var elapsed = 0.0
    for i in 0..<6:
      let start = now()
      let batch = d.beginBatch()
      try:
        batch.effect(effects,a,b,kind,0.2'f32,0.5'f32)
        let f = batch.submit()
        try: f.wait()
        finally: f.close()
      finally: batch.close()
      if i > 0: elapsed += now()-start
    echo $(%*{"width":w,"height":h,"effect": $kind,"seconds":elapsed/5,
             "device":d.deviceName()})
main()
