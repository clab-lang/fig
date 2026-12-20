## supply changing parameters to a fragment shader

import fig
import fig/gpu
import fig/shaders

proc main() =
  initialize()
  defer: shutdown()
  let d = initGpu()
  defer: d.close()
  let window = d.gpuWindow(800,600,"Custom shader")
  defer: window.close()
  let present = d.presentationPipeline(window)
  defer: present.close()
  let water = d.loadGraphicsPipeline("phase3/shaders/fullscreen.vert.spv",
    "phase3/shaders/water.frag.spv",fragmentUniforms=1)
  defer: water.close()
  let target = d.renderTarget(800,600)
  defer: target.close()
  let sample = d.sampler()
  defer: sample.close()
  var event: Event
  var input: Input
  var clock = initClock(60)
  var time = 0'f32
  var frames = 0
  while not input.quitRequested:
    time += clock.tick().float32
    input.beginFrame()
    while pollEvent(event): input.update(event)
    if input.pressed(keyEscape): break
    let batch = d.beginBatch()
    try:
      batch.renderPass(water,target,[],nil,[],3,
        fragmentParams=[uniformData([time,0.12'f32,0,0])])
      let f = batch.submit()
      f.close()
    finally: batch.close()
    window.present(present,target,sample)
    inc frames
    when defined(smokeTest):
      if frames >= 3: break

main()
