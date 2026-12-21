## check gpu compute on sdl

import std/[unittest, math]
import fig/gpu

const shaderDir = "phase3/shaders/"
proc kernel(d: GpuDevice, name: string, ro, rw: int,
            local: array[3,int] = [64,1,1], uniforms = 0): Kernel =
  d.loadComputeShader(shaderDir & name & ".comp.spv",ro,rw,local,uniforms)

proc near(a,b: float32): bool = abs(a-b) <= 0.0001'f32*max(1'f32,abs(b))

suite "GPU compute on SDL":
  test "vectors, scaling, activation, repeated passes and asynchronous reads":
    let d = initGpu(driver="vulkan")
    defer: d.close()
    check d.backend() == "vulkan"
    check d.supports(spirv)
    let add = d.kernel("add",2,1)
    defer: add.close()
    let scale = d.kernel("scale",1,1,uniforms=1)
    defer: scale.close()
    let relu = d.kernel("relu",1,1)
    defer: relu.close()
    for n in [1,63,64,65,1003]:
      var x = newSeq[float32](n)
      var y = newSeq[float32](n)
      for i in 0..<n:
        x[i] = i.float32*0.01'f32-2
        y[i] = 1.5'f32-i.float32*0.005'f32
      let a = d.buffer(x)
      let b = d.buffer(y)
      let c = buffer[float32](d,n)
      let e = buffer[float32](d,n)
      let outp = buffer[float32](d,n)
      try:
        let batch = d.beginBatch()
        try:
          batch.dispatch(add,[a,b],[c],[groupsFor(n,64),1,1])
          batch.pushUniform(0,[2'f32,0,0,0])
          batch.dispatch(scale,[c],[e],[groupsFor(n,64),1,1])
          batch.dispatch(relu,[e],[outp],[groupsFor(n,64),1,1])
          let fence = batch.submit()
          try: fence.wait()
          finally: fence.close()
        finally: batch.close()
        let pending = outp.readAsync()
        try:
          discard pending.ready()
          let actual = pending.read()
          for i in 0..<n:
            check near(actual[i],max(0'f32,(x[i]+y[i])*2))
        finally: pending.close()
      finally:
        outp.close(); e.close(); c.close(); b.close(); a.close()

  test "matrix multiplication with nonmultiple dimensions":
    let d = initGpu()
    defer: d.close()
    let k = d.kernel("matmul",2,1,[8,8,1],1)
    defer: k.close()
    for dims in [(3,5,4),(9,11,7)]:
      let (m,n,p) = dims
      var a = newSeq[float32](m*p)
      var b = newSeq[float32](p*n)
      for i in 0..<a.len: a[i] = (i mod 7).float32*0.25'f32
      for i in 0..<b.len: b[i] = (i mod 5).float32-2
      let aa = d.buffer(a)
      let bb = d.buffer(b)
      let cc = buffer[float32](d,m*n)
      try:
        let batch = d.beginBatch()
        try:
          batch.pushUniform(0,[m.uint32,n.uint32,p.uint32,0'u32])
          batch.dispatch(k,[aa,bb],[cc],[groupsFor(n,8),groupsFor(m,8),1])
          let f = batch.submit()
          try: f.wait()
          finally: f.close()
        finally: batch.close()
        let output = cc.read()
        for y in 0..<m:
          for x in 0..<n:
            var refval = 0'f32
            for z in 0..<p: refval += a[y*p+z]*b[z*n+x]
            check near(output[y*n+x],refval)
      finally: cc.close(); bb.close(); aa.close()

  test "parallel reduction":
    let d = initGpu()
    defer: d.close()
    let k = d.kernel("reduce",1,1)
    defer: k.close()
    for n in [1,65,1027]:
      var a = newSeq[float32](n)
      for i in 0..<n: a[i] = (i mod 5).float32
      let src = d.buffer(a)
      let dst = buffer[float32](d,groupsFor(n,64))
      try:
        k.dispatch([src],[dst],[groupsFor(n,64),1,1])
        var got = 0'f32
        for v in dst.read(): got += v
        var expected = 0'f32
        for v in a: expected += v
        check near(got,expected)
      finally: dst.close(); src.close()

  test "particle position update":
    let d = initGpu()
    defer: d.close()
    let k = d.kernel("particles",2,1,uniforms=1)
    defer: k.close()
    type Pair = array[2,float32]
    for n in [3,67]:
      var pos, vel = newSeq[Pair](n)
      for i in 0..<n:
        pos[i] = [i.float32,2'f32]
        vel[i] = [1'f32,-3'f32]
      let a = d.buffer(pos)
      let b = d.buffer(vel)
      let c = buffer[Pair](d,n)
      try:
        let batch = d.beginBatch()
        try:
          batch.pushUniform(0,[0.5'f32,0,0,0])
          batch.dispatch(k,[a,b],[c],[groupsFor(n,64),1,1])
          let f = batch.submit()
          try: f.wait()
          finally: f.close()
        finally: batch.close()
        let got = c.read()
        for i in 0..<n:
          check near(got[i][0],pos[i][0]+0.5)
          check near(got[i][1],0.5)
      finally: c.close(); b.close(); a.close()

  test "cellular automata with wraparound":
    let d = initGpu()
    defer: d.close()
    let k = d.kernel("life",1,1,[8,8,1],1)
    defer: k.close()
    for (w,h) in [(3,5),(17,13)]:
      var cells = newSeq[uint32](w*h)
      for i in 0..<cells.len: cells[i] = (i mod 3 == 0).uint32
      let src = d.buffer(cells)
      let dst = buffer[uint32](d,w*h)
      try:
        let batch = d.beginBatch()
        try:
          batch.pushUniform(0,[w.uint32,h.uint32,0'u32,0'u32])
          batch.dispatch(k,[src],[dst],[groupsFor(w,8),groupsFor(h,8),1])
          let f = batch.submit()
          try: f.wait()
          finally: f.close()
        finally: batch.close()
        let got = dst.read()
        for y in 0..<h:
          for x in 0..<w:
            var n = 0'u32
            for dy in -1..1:
              for dx in -1..1:
                if dx != 0 or dy != 0: n += cells[((y+dy+h) mod h)*w+(x+dx+w) mod w]
            check got[y*w+x] == (n == 3 or (n == 2 and cells[y*w+x] != 0)).uint32
      finally: dst.close(); src.close()

  test "validation and lifetime":
    let d = initGpu()
    let a = d.buffer([1'f32,2,3,4])
    let b = buffer[float32](d,4)
    let k = d.kernel("relu",1,1)
    expect GpuError: d.close()
    expect GpuError: a.upload([1'f32,2],3)
    expect GpuError: discard a.read(3,2)
    expect GpuError: discard d.computeShader("invalid",1,1)
    let batch = d.beginBatch()
    expect GpuError: a.close()
    expect GpuError: batch.dispatch(k,[a],[a],[1,1,1])
    expect GpuError: batch.dispatch(k,[a],[b],[0,1,1])
    batch.close()
    let copy = d.beginBatch()
    copy.copyBuffer(a,b,0,0,16)
    let f = copy.submit()
    f.wait()
    f.close()
    check b.read() == @[1'f32,2,3,4]
    k.close(); b.close(); a.close(); d.close()

  test "three dimensional dispatch with partial groups":
    let d = initGpu()
    defer: d.close()
    check "vulkan" in gpuDrivers()
    check supportsDriver("vulkan")
    let k = d.kernel("volume",0,1,[2,2,2],1)
    defer: k.close()
    let output = buffer[uint32](d,5*3*4)
    defer: output.close()
    let batch = d.beginBatch()
    try:
      batch.pushUniform(0,[5'u32,3,4,0])
      batch.dispatch(k,newSeq[GpuBuffer](),[output],[3,2,2])
      let fence = batch.submit()
      try: fence.wait()
      finally: fence.close()
    finally: batch.close()
    let values = output.read()
    for i,v in values: check v == i.uint32

  test "reject extreme host ranges before arithmetic":
    let d = initGpu()
    defer: d.close()
    let values = d.buffer([1'f32])
    defer: values.close()
    expect GpuError: discard values.readAsync(low(int))
    expect GpuError: discard d.computeShader("", high(int), 1)
    expect GpuError: discard d.computeShader("bad", high(int), 1)
    let missing: Readback[float32] = nil
    expect GpuError: discard missing.ready()
    expect GpuError: discard missing.read()

  test "scoped resources unwind after an exception":
    withGpu(device):
      expect ValueError:
        withGpuResource(values, device.buffer([3'f32])):
          check values.read() == @[3'f32]
          raise newException(ValueError,"intentional")

  test "persistent storage survives repeated submissions and readbacks":
    withGpu(device):
      withGpuResource(kernel, device.kernel("relu",1,1)):
        withGpuResource(source, device.buffer([-1'f32,2,-3,4])):
          withGpuResource(output, buffer[float32](device,4)):
            for iteration in 1..1000:
              kernel.dispatch([source],[output],[1,1,1])
              if iteration mod 50 == 0:
                withGpuResource(ticket, output.readAsync()):
                  check ticket.read() == @[0'f32,2,0,4]

  test "readback observes repeated submissions and keeps its snapshot":
    withGpu(device):
      withGpuResource(kernel, device.kernel("relu",1,1)):
        withGpuResource(source, device.buffer([-1'f32,2,-3,4])):
          withGpuResource(output, buffer[float32](device,4)):
            for iteration in 1..100:
              kernel.dispatch([source],[output],[1,1,1])
              if iteration mod 20 == 0:
                withGpuResource(ticket, output.readAsync()):
                  source.upload([5'f32,-6,7,-8])
                  kernel.dispatch([source],[output],[1,1,1])
                  check ticket.read() == @[0'f32,2,0,4]
                  source.upload([-1'f32,2,-3,4])
