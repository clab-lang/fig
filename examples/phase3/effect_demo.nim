## apply a built in filter to a render target

import fig
import fig/gpu
import fig/shaders

proc main() =
  initialize()
  defer: shutdown()
  let d = initGpu()
  defer: d.close()
  let window = d.gpuWindow(800,600,"Fig effects")
  defer: window.close()
  let present = d.presentationPipeline(window)
  defer: present.close()
  let gradient = d.loadGraphicsPipeline("phase3/shaders/fullscreen.vert.spv",
                                        "phase3/shaders/gradient.frag.spv")
  defer: gradient.close()
  let effects = d.initEffects()
  defer: effects.close()
  let scene = d.renderTarget(800,600)
  let result = d.renderTarget(800,600)
  defer: scene.close()
  defer: result.close()
  var event: Event
  var input: Input
  var clock = initClock(60)
  var frames = 0
  while not input.quitRequested:
    discard clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    if input.pressed(keyEscape): break
    let batch = d.beginBatch()
    try:
      batch.renderPass(gradient,scene,[],nil,[],3)
      batch.effect(effects,scene,result,vignette,0.8'f32)
      let f = batch.submit()
      f.close()
    finally: batch.close()
    window.present(present,result,effects.sampler)
    inc frames
    when defined(smokeTest):
      if frames >= 3: break

main()
