## separate transfer costs from repeated device computation

import std/[monotimes, os, strutils, json, math]
import fig/gpu

proc now(): float = getMonoTime().ticks.float64 / 1e9

proc main() =
  let n = parseInt(paramStr(1))
  let iterations = parseInt(paramStr(2))
  var input = newSeq[float32](n)
  var output = newSeq[float32](n)
  for i in 0..<n: input[i] = (i mod 101).float32 - 50
  let t0 = now()
  let device = initGpu()
  let initTime = now()-t0
  defer: device.close()
  let t1 = now()
  let kernel = device.loadComputeShader("phase3/shaders/relu.comp.spv",1,1)
  let pipelineTime = now()-t1
  defer: kernel.close()
  let src = buffer[float32](device,n)
  let dst = buffer[float32](device,n)
  defer: src.close()
  defer: dst.close()
  let t2 = now()
  src.upload(input)
  let uploadTime = now()-t2
  # warm up pipeline and driver before measuring.
  kernel.dispatch([src],[dst],[groupsFor(n,64),1,1])
  device.waitIdle()
  let t3 = now()
  for iteration in 0..<iterations:
    for i in 0..<n: output[i] = max(input[i],0'f32)
  let cpuTime = (now()-t3)/iterations.float
  let t4 = now()
  for iteration in 0..<iterations:
    let batch = device.beginBatch()
    try:
      batch.dispatch(kernel,[src],[dst],[groupsFor(n,64),1,1])
      let f = batch.submit()
      try: f.wait()
      finally: f.close()
    finally: batch.close()
  let persistent = (now()-t4)/iterations.float
  let t5 = now()
  let check = dst.read()
  let downloadTime = now()-t5
  for i in 0..<n:
    if abs(check[i]-output[i]) > 1e-5: quit("Mismatch",1)
  let t6 = now()
  for iteration in 0..<iterations:
    src.upload(input)
    kernel.dispatch([src],[dst],[groupsFor(n,64),1,1])
    let data = dst.read()
    if data.len != n: quit("Invalid download",1)
  let transfer = (now()-t6)/iterations.float
  echo $(%*{"n":n,"iterations":iterations,"backend":device.backend(),
    "device":device.deviceName(),"initSeconds":initTime,"pipelineSeconds":pipelineTime,
    "uploadSeconds":uploadTime,"downloadSeconds":downloadTime,"cpuSeconds":cpuTime,
    "persistentCompletedSeconds":persistent,"transferIterationSeconds":transfer})

main()
