## feed simulated positions directly into a vertex shader

import std/[random, math]
import fig
import fig/ui
import fig/gpu
import fig/shaders

const
  W = 800
  H = 600
  Count = 4000
  ShaderDir = "phase3/shaders/"

type Demo = ref object
  device: GpuDevice
  source, destination: Buffer[array[4,float32]]
  update: Kernel
  particles, presentPipe: GraphicsPipeline
  effects: Effects
  scene, processed, finalImage: RenderTarget
  window: GpuWindow

proc close(d: Demo) =
  if d == nil: return
  if d.presentPipe != nil: d.presentPipe.close()
  if d.particles != nil: d.particles.close()
  if d.effects != nil: d.effects.close()
  if d.finalImage != nil: d.finalImage.close()
  if d.processed != nil: d.processed.close()
  if d.scene != nil: d.scene.close()
  if d.update != nil: d.update.close()
  if d.destination != nil: d.destination.close()
  if d.source != nil: d.source.close()
  if d.window != nil: d.window.close()
  if d.device != nil: d.device.close()

proc initialState(): seq[array[4,float32]] =
  var rng = initRand(42)
  result = newSeq[array[4,float32]](Count)
  for p in result.mitems:
    p = [rng.rand(W.float).float32,rng.rand(H.float).float32,
         rng.rand(-90.0..90.0).float32,rng.rand(-90.0..90.0).float32]

proc initDemo(): Demo =
  result = Demo()
  try:
    result.device = initGpu()
    let d = result.device
    result.source = d.buffer(initialState())
    result.destination = buffer[array[4,float32]](d,Count)
    result.update = d.loadComputeShader(ShaderDir & "bounce.comp.spv",1,1,uniforms=1)
    result.particles = d.loadGraphicsPipeline(ShaderDir & "world_particles.vert.spv",
      ShaderDir & "particles.frag.spv",vertexBuffers=1,vertexUniforms=1)
    result.effects = d.initEffects()
    result.scene = d.renderTarget(W,H)
    result.processed = d.renderTarget(W,H)
    result.finalImage = d.renderTarget(W,H)
    result.window = d.gpuWindow(W,H,"GPU particles")
    result.presentPipe = d.presentationPipeline(result.window)
  except:
    result.close()
    raise

proc frame(d: Demo, elapsed: float32, paused: bool, selected: Effect,
           strength, time: float32, camera: Camera) =
  let batch = d.device.beginBatch()
  try:
    if not paused:
      batch.pushUniform(0,[elapsed,W.float32,H.float32,0'f32])
      batch.dispatch(d.update,[d.source],[d.destination],[groupsFor(Count,64),1,1])
    let positions = if paused: d.source else: d.destination
    batch.renderPass(d.particles,d.scene,[],nil,[GpuBuffer(positions)],6,instances=Count,
      vertexParams=[cameraUniform(camera,W,H)],color=[0.015'f32,0.02,0.04,1])
    batch.effect(d.effects,d.scene,d.processed,selected,strength,time)
    batch.effect(d.effects,d.processed,d.finalImage,vignette,0.7'f32)
    let fence = batch.submit()
    fence.close()
    if not paused: swap(d.source,d.destination)
  finally: batch.close()
  d.window.present(d.presentPipe,d.finalImage,d.effects.sampler)

var controls = initUi()
var demo: Demo
var speed = 1.0
var strength = 1.0
var paused = false
var choice = 1
let names = ["Identity","Glow","Grayscale","Wave","Vignette","Noise"]
let choices = [identity,glow,grayscale,wave,vignette,noise]
var history = newSeq[float](120)
var frameNumber = 0
var elapsed = 0.0
var camera = initCamera()

game(360,600,"Fig GPU controls"):
  if demo == nil:
    demo = initDemo()
    onGameClose(proc() = demo.close())
  background rgb(22,25,32)
  history[frameNumber mod history.len] = dt*1000
  uiFrame(controls,window,input):
    panel("Particle controls",rect(8,8,344,400)):
      discard slider("Speed",speed,0,4)
      discard slider("Effect strength",strength,0,3)
      discard checkbox("Paused",paused)
      discard dropdown("Effect",choice,names)
      if button("Reset"):
        demo.source.upload(initialState())
        elapsed = 0
      statistic("FPS",fps.int)
      statistic("Particles",Count)
      performanceGraph("Frame time (ms)",history)
  elapsed += dt
  if not controls.keyboardCaptured():
    camera.position += movement(Arrows)*120*dt
  demo.frame(min(dt,0.05).float32*speed.float32,paused,choices[choice],
             strength.float32,elapsed.float32,camera)
  inc frameNumber
  if pressed(keyEscape): stopGame()
  when defined(smokeTest):
    if frameNumber >= 5: stopGame()
