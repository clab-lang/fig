## Measure completed Metal compute dispatches after warmup.
import std/[os, strutils, json, monotimes, times]
import fig/gpu
const support = currentSourcePath().parentDir.parentDir / "phase2/bench_support.h"
proc peakRss(): clong {.importc: "fig_peak_rss", header: support.}
proc main() =
  let n = parseInt(paramStr(1))
  let device = initGpu()
  defer: device.close()
  let kernel = device.loadComputeShader("phase3/shaders/relu.comp.spv",1,1)
  defer: kernel.close()
  let src = device.buffer(newSeq[float32](n))
  let dst = buffer[float32](device,n)
  defer: src.close()
  defer: dst.close()
  var samples: seq[float]
  for i in 0..<151:
    let start = getMonoTime()
    let batch = device.beginBatch()
    try:
      batch.dispatch(kernel,[src],[dst],[groupsFor(n,64),1,1])
      let fence = batch.submit()
      try: fence.wait()
      finally: fence.close()
    finally: batch.close()
    if i >= 30: samples.add((getMonoTime()-start).inNanoseconds.float / 1e6)
  echo $(%*{"mode":"gpu_compute","n":n,"samples_ms":samples,
            "backend":device.backend(),"device":device.deviceName(),"peak_kib":peakRss().int})
main()
