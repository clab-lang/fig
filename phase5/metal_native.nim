## Run on Apple Silicon with a desktop session.
import fig/gpu
import fig/shaders

proc main() =
  let device = initGpu(driver="metal",format=metalSource)
  defer: device.close()
  echo "GPU backend: ", device.backend()
  block:
    let source = device.renderTarget(8,8)
    let target = device.renderTarget(8,8)
    let effects = device.initEffects()
    defer: source.close()
    defer: target.close()
    defer: effects.close()
    var pixels = newSeq[uint8](8*8*4)
    for i in 0..<64:
      pixels[i*4] = 80
      pixels[i*4+1] = 100
      pixels[i*4+2] = 120
      pixels[i*4+3] = 255
    source.uploadPixels(pixels)
    let batch = device.beginBatch()
    try:
      batch.effect(effects,source,target,identity)
      let fence = batch.submit()
      try: fence.wait()
      finally: fence.close()
    finally: batch.close()
    let actual = target.readPixels()
    for i in 0..<pixels.len:
      doAssert abs(actual[i].int-pixels[i].int) <= 2
    echo "Metal identity readback passed"

main()
