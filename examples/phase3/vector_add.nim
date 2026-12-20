## add vectors on the gpu and download the result

import fig/gpu

proc main() =
  let device = initGpu()
  defer: device.close()
  let a = device.buffer([1'f32, 2, 3])
  defer: a.close()
  let b = device.buffer([4'f32, 5, 6])
  defer: b.close()
  let resultBuffer = buffer[float32](device, 3)
  defer: resultBuffer.close()
  let add = device.loadComputeShader("phase3/shaders/add.comp.spv", 2, 1)
  defer: add.close()
  add.dispatch([a,b], [resultBuffer], [groupsFor(3,64),1,1])
  echo resultBuffer.read()

main()
