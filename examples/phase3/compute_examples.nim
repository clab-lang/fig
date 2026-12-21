## run from the repository root. the CPU comparisons live in tests/gpu_phase3.nim.
import fig/gpu

const shaders = "phase3/shaders/"

proc unary(d: GpuDevice, name: string) =
  let source = d.buffer([-2'f32,-1,0,1,2])
  defer: source.close()
  let output = buffer[float32](d,5)
  defer: output.close()
  let kernel = d.loadComputeShader(shaders & name & ".comp.spv",1,1,uniforms=ord(name == "scale"))
  defer: kernel.close()
  let batch = d.beginBatch()
  try:
    if name == "scale": batch.pushUniform(0,[3'f32,0,0,0])
    batch.dispatch(kernel,[source],[output],[1,1,1])
    let fence = batch.submit()
    try: fence.wait()
    finally: fence.close()
  finally: batch.close()
  echo name, ": ", output.read()

proc matrix(d: GpuDevice) =
  let a = d.buffer([1'f32,2,3,4])
  defer: a.close()
  let b = d.buffer([5'f32,6,7,8])
  defer: b.close()
  let c = buffer[float32](d,4)
  defer: c.close()
  let k = d.loadComputeShader(shaders & "matmul.comp.spv",2,1,[8,8,1],1)
  defer: k.close()
  let batch = d.beginBatch()
  try:
    batch.pushUniform(0,[2'u32,2,2,0])
    batch.dispatch(k,[a,b],[c],[1,1,1])
    let fence = batch.submit()
    try: fence.wait()
    finally: fence.close()
  finally: batch.close()
  echo "matrix: ", c.read()

proc reduction(d: GpuDevice) =
  let a = d.buffer([1'f32,2,3,4,5])
  defer: a.close()
  let partial = buffer[float32](d,1)
  defer: partial.close()
  let k = d.loadComputeShader(shaders & "reduce.comp.spv",1,1)
  defer: k.close()
  k.dispatch([a],[partial],[1,1,1])
  echo "sum: ", partial.read()[0]

proc particles(d: GpuDevice) =
  type Pair = array[2,float32]
  let positions = d.buffer([[1'f32,2],[3'f32,4]])
  defer: positions.close()
  let velocities = d.buffer([[2'f32,0],[0'f32,-1]])
  defer: velocities.close()
  let next = buffer[Pair](d,2)
  defer: next.close()
  let k = d.loadComputeShader(shaders & "particles.comp.spv",2,1,uniforms=1)
  defer: k.close()
  let batch = d.beginBatch()
  try:
    batch.pushUniform(0,[0.5'f32,0,0,0])
    batch.dispatch(k,[positions,velocities],[next],[1,1,1])
    let fence = batch.submit()
    try: fence.wait()
    finally: fence.close()
  finally: batch.close()
  echo "particles: ", next.read()

proc life(d: GpuDevice) =
  let cells = d.buffer([0'u32,1,0,0,1,0,0,1,0])
  defer: cells.close()
  let next = buffer[uint32](d,9)
  defer: next.close()
  let k = d.loadComputeShader(shaders & "life.comp.spv",1,1,[8,8,1],1)
  defer: k.close()
  let batch = d.beginBatch()
  try:
    batch.pushUniform(0,[3'u32,3,0,0])
    batch.dispatch(k,[cells],[next],[1,1,1])
    let fence = batch.submit()
    try: fence.wait()
    finally: fence.close()
  finally: batch.close()
  echo "life: ", next.read()

proc main() =
  let device = initGpu()
  defer: device.close()
  device.unary("scale")
  device.unary("relu")
  device.matrix()
  device.reduction()
  device.particles()
  device.life()
main()
