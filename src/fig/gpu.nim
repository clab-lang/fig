## optional SDL GPU compute API. all sizes and offsets at the native boundary are bytes.
import std/[os, sets, typetraits, strutils]
import ./[core, native]
const gpuDir = currentSourcePath().parentDir
{.passC: "-I\"" & gpuDir & "\"".}
{.passL: "-lSDL3".}
const hdr = "gpu_bridge.h"
type
  GpuError* = object of FigError
  ShaderFormat* = enum spirv, dxil, metalLib, metalSource
  GpuDevice* = ref object
    p: pointer
    resources: int
    recording: bool
  GpuBuffer* = ref object of RootObj
    p: pointer
    device: GpuDevice
    bytes: int
  Buffer*[T] = ref object of GpuBuffer
    count: int
  Kernel* = ref object
    p: pointer
    device: GpuDevice
    ro, rw, uniforms: int
    sizeUniform: bool
    local: array[3, int]
  TransferBuffer* = ref object
    p: pointer
    device: GpuDevice
    bytes: int
  Batch* = ref object
    p: pointer
    device: GpuDevice
    pushed: HashSet[int]
  Fence* = ref object
    p: pointer
    device: GpuDevice
  Readback*[T] = ref object
    transfer: TransferBuffer
    fence: Fence
    count: int
  UniformBuffer*[T] = object
    ## host-side std140 bytes pushed into a command buffer.
    value*: T

proc nativeDevice(driver: cstring, formats: uint32, debug: bool): pointer {.importc:"fg_device", header:hdr.}
proc destroyDevice(p: pointer) {.importc:"fg_destroy_device", header:hdr.}
proc driverRaw(p: pointer): cstring {.importc:"SDL_GetGPUDeviceDriver", header:"<SDL3/SDL_gpu.h>".}
proc formatsRaw(p: pointer): uint32 {.importc:"SDL_GetGPUShaderFormats", header:"<SDL3/SDL_gpu.h>".}
proc bufferRaw(d: pointer, size, usage: uint32): pointer {.importc:"fg_buffer", header:hdr.}
proc storageUsage(): uint32 {.importc:"fg_storage_usage", header:hdr.}
proc releaseBuffer(d,p: pointer) {.importc:"SDL_ReleaseGPUBuffer", header:"<SDL3/SDL_gpu.h>".}
proc transferRaw(d: pointer, size: uint32, download: bool): pointer {.importc:"fg_transfer", header:hdr.}
proc releaseTransfer(d,p: pointer) {.importc:"SDL_ReleaseGPUTransferBuffer", header:"<SDL3/SDL_gpu.h>".}
proc mapRaw(d,p: pointer, cycle: bool): pointer {.importc:"fg_map", header:hdr.}
proc unmapRaw(d,p: pointer) {.importc:"fg_unmap", header:hdr.}
proc kernelRaw(d, code: pointer, size: csize_t, entry: cstring, format, ro, rw, uniforms,x,y,z: uint32): pointer {.importc:"fg_kernel", header:hdr.}
proc releaseKernel(d,p: pointer) {.importc:"SDL_ReleaseGPUComputePipeline", header:"<SDL3/SDL_gpu.h>".}
proc acquire(d: pointer): pointer {.importc:"SDL_AcquireGPUCommandBuffer", header:"<SDL3/SDL_gpu.h>".}
proc cancel(p: pointer): bool {.importc:"SDL_CancelGPUCommandBuffer", header:"<SDL3/SDL_gpu.h>".}
proc submitRaw(p: pointer): pointer {.importc:"SDL_SubmitGPUCommandBufferAndAcquireFence", header:"<SDL3/SDL_gpu.h>".}
proc releaseFence(d,p: pointer) {.importc:"SDL_ReleaseGPUFence", header:"<SDL3/SDL_gpu.h>".}
proc waitRaw(d,p: pointer): bool {.importc:"fg_wait", header:hdr.}
proc queryRaw(d,p: pointer): bool {.importc:"SDL_QueryGPUFence", header:"<SDL3/SDL_gpu.h>".}
proc idleRaw(d: pointer): bool {.importc:"SDL_WaitForGPUIdle", header:"<SDL3/SDL_gpu.h>".}
proc uploadRaw(cmd,t,b: pointer, off,size: uint32): bool {.importc:"fg_upload", header:hdr.}
proc downloadRaw(cmd,b,t: pointer, off,size: uint32): bool {.importc:"fg_download", header:hdr.}
proc copyRaw(cmd,a,b: pointer, sa,sb,size: uint32): bool {.importc:"fg_copy", header:hdr.}
proc dispatchRaw(cmd,k: pointer, ro: ptr pointer, nr: uint32, rw: ptr pointer, nw,x,y,z: uint32): bool {.importc:"fg_dispatch", header:hdr.}
proc uniformRaw(cmd: pointer, slot: uint32, data: pointer, size: uint32) {.importc:"SDL_PushGPUComputeUniformData", header:"<SDL3/SDL_gpu.h>".}

proc problem(message: string) {.noreturn.} =
  raise newException(GpuError, message)
proc checked(p: pointer, op: string): pointer =
  if p == nil: problem(op & ": " & $sdlError())
  p
proc ok(value: bool, op: string) =
  if not value: problem(op & ": " & $sdlError())
proc fmt(f: ShaderFormat): uint32 =
  case f
  of spirv: 2
  of dxil: 8
  of metalLib: 32
  of metalSource: 16
proc shaderFormatFlag*(format: ShaderFormat): uint32 = fmt(format)
proc valid(d: GpuDevice) =
  if d == nil or d.p == nil: problem("GPU device is closed")
proc idleRecording(d: GpuDevice) =
  d.valid()
  if d.recording: problem("Finish or cancel the active GPU batch first")
proc checkedSize(n: int): uint32 =
  if n <= 0 or n mod 4 != 0 or n.uint64 > high(uint32).uint64:
    problem("GPU byte size must be positive, 4-byte aligned and fit uint32")
  n.uint32

when defined(macosx):
  const defaultGpuFormat* = metalSource
else:
  const defaultGpuFormat* = spirv

proc initGpu*(driver = "", format = defaultGpuFormat, debug = false): GpuDevice =
  ## requires SDL video initialization internally. no window is created.
  let p = checked(nativeDevice(if driver.len == 0: nil else: driver.cstring, fmt(format), debug), "Create GPU device")
  GpuDevice(p:p)
proc backend*(d: GpuDevice): string =
  ## read the selected gpu driver
  d.valid()
  $driverRaw(d.p)
proc shaderFormats*(d: GpuDevice): uint32 =
  ## return the supported shader formats as a bit mask
  d.valid()
  formatsRaw(d.p)
proc waitIdle*(d: GpuDevice) =
  ## block until all submitted work finishes
  d.idleRecording()
  ok(idleRaw(d.p), "Wait for GPU")
proc close*(d: GpuDevice) =
  ## close the device after all children and active batches are gone
  if d == nil or d.p == nil: return
  if d.resources != 0: problem("Close GPU resources before the device")
  if d.recording: problem("Cancel the active GPU batch before closing the device")
  destroyDevice(d.p)
  d.p = nil

proc buffer*[T](d: GpuDevice, count: int): Buffer[T] =
  ## create device storage for typed elements and close it before the device
  when not supportsCopyMem(T):
    {.error: "GPU elements must be plain copyable data".}
  d.idleRecording()
  if count <= 0 or count > high(int) div sizeof(T): problem("Invalid GPU element count")
  let bytes = checkedSize(count*sizeof(T)).int
  let p = checked(bufferRaw(d.p,bytes.uint32,storageUsage()),"Create GPU buffer")
  inc d.resources
  Buffer[T](p:p,device:d,bytes:bytes,count:count)
proc len*[T](b: Buffer[T]): int =
  ## count stored elements
  b.count
proc byteSize*(b: GpuBuffer): int =
  ## measure storage in bytes rather than elements
  if b == nil or b.p == nil: problem("GPU buffer is closed")
  b.bytes
proc close*(b: GpuBuffer) =
  ## release storage after recording ends and before closing its device
  if b == nil or b.p == nil: return
  b.device.idleRecording()
  releaseBuffer(b.device.p,b.p)
  b.p = nil
  dec b.device.resources

proc transferBuffer*(d: GpuDevice, bytes: int): TransferBuffer =
  ## reserve reusable staging space for uploads
  d.idleRecording()
  let p = checked(transferRaw(d.p,checkedSize(bytes),false),"Create upload transfer")
  inc d.resources
  TransferBuffer(p:p,device:d,bytes:bytes)
proc close*(t: TransferBuffer) =
  ## release staging memory after recording the last copy
  if t == nil or t.p == nil: return
  t.device.idleRecording()
  releaseTransfer(t.device.p,t.p)
  t.p = nil
  dec t.device.resources
proc write*[T](t: TransferBuffer, data: openArray[T]) =
  ## copy host data into the staging buffer
  when not supportsCopyMem(T): {.error: "Transfer elements must be plain copyable data".}
  if t == nil or t.p == nil: problem("Transfer buffer is closed")
  t.device.idleRecording()
  if data.len == 0 or data.len > t.bytes div sizeof(T): problem("Transfer write out of bounds")
  discard checkedSize(data.len*sizeof(T))
  let p = checked(mapRaw(t.device.p,t.p,true),"Map upload transfer")
  copyMem(p, unsafeAddr data[0], data.len*sizeof(T))
  unmapRaw(t.device.p,t.p)

proc computeShader*(d: GpuDevice, code: string, readOnly, readWrite: int,
                    local: array[3,int] = [64,1,1], uniforms = 0,
                    entry = "main", format = spirv): Kernel =
  ## build a reusable pipeline from compiled code and its binding counts
  d.idleRecording()
  if code.len == 0 or entry.len == 0 or readOnly < 0 or readWrite < 0 or uniforms < 0 or
      readOnly > 32 or readWrite > 32-readOnly or uniforms > 4 or local[0] <= 0 or local[1] <= 0 or local[2] <= 0:
    problem("Invalid compute shader layout")
  for dimension in local:
    if dimension.uint64 > high(uint32).uint64: problem("Workgroup dimension exceeds uint32")
  if (d.shaderFormats() and fmt(format)) == 0: problem("Shader format unsupported by device")
  if format == spirv and (code.len < 20 or code.len mod 4 != 0 or code[0..3] != "\x03\x02\x23\x07"):
    problem("Invalid SPIR-V header")
  let sizeUniform = format == metalSource and code.startsWith("// fig-size-uniform " & $uniforms & "\n")
  if sizeUniform and (uniforms >= 4 or readOnly+readWrite+uniforms > 32): problem("Invalid Metal size uniform layout")
  let nativeUniforms = uniforms + ord(sizeUniform)
  let p = checked(kernelRaw(d.p,unsafeAddr code[0],code.len.csize_t,entry.cstring,fmt(format),
    readOnly.uint32,readWrite.uint32,nativeUniforms.uint32,local[0].uint32,local[1].uint32,local[2].uint32),
    "Create compute pipeline")
  inc d.resources
  Kernel(p:p,device:d,ro:readOnly,rw:readWrite,uniforms:uniforms,local:local,sizeUniform:sizeUniform)
proc loadComputeShader*(d: GpuDevice, path: string, readOnly, readWrite: int,
                         local: array[3,int] = [64,1,1], uniforms = 0,
                         entry = "main", format = spirv): Kernel =
  ## read a compiled kernel from disk and create its pipeline
  if format == spirv and (d.shaderFormats() and fmt(spirv)) == 0 and (d.shaderFormats() and fmt(metalSource)) != 0:
    let metalPath = path.changeFileExt("msl")
    if not fileExists(metalPath): problem("Metal shader sidecar missing: " & metalPath)
    d.computeShader(readFile(metalPath),readOnly,readWrite,local,uniforms,"main0",metalSource)
  else:
    d.computeShader(readFile(path),readOnly,readWrite,local,uniforms,entry,format)
proc close*(k: Kernel) =
  ## release the compute pipeline outside an active recording
  if k == nil or k.p == nil: return
  k.device.idleRecording()
  releaseKernel(k.device.p,k.p)
  k.p = nil
  dec k.device.resources

proc beginBatch*(d: GpuDevice): Batch =
  ## start recording commands for a later submission
  d.idleRecording()
  let p = checked(acquire(d.p),"Acquire GPU command buffer")
  d.recording = true
  Batch(p:p,device:d)
proc valid(b: Batch) =
  if b == nil or b.p == nil: problem("GPU batch is closed")
proc close*(b: Batch) =
  ## cancel an unsubmitted batch and allow a new recording
  if b == nil or b.p == nil: return
  let p = b.p
  b.p = nil
  b.device.recording = false
  ok(cancel(p),"Cancel GPU batch")
proc submit*(b: Batch): Fence =
  ## send recorded commands and return a fence to track completion
  b.valid()
  let p = b.p
  b.p = nil
  b.device.recording = false
  let f = checked(submitRaw(p),"Submit GPU batch")
  inc b.device.resources
  Fence(p:f,device:b.device)
proc wait*(f: Fence) =
  ## block until the submitted batch finishes
  if f == nil or f.p == nil: problem("GPU fence is closed")
  ok(waitRaw(f.device.p,f.p),"Wait for GPU fence")
proc ready*(f: Fence): bool =
  ## check completion without blocking
  if f == nil or f.p == nil: problem("GPU fence is closed")
  queryRaw(f.device.p,f.p)
proc close*(f: Fence) =
  ## drop the fence without waiting for submitted commands
  if f == nil or f.p == nil: return
  f.device.idleRecording()
  releaseFence(f.device.p,f.p)
  f.p = nil
  dec f.device.resources

proc checkBuffer(b: GpuBuffer, d: GpuDevice) =
  if b == nil or b.p == nil or b.device != d: problem("Buffer is closed or belongs to another device")
proc region(b: GpuBuffer, offset, size: int) =
  if offset < 0 or size <= 0 or offset mod 4 != 0 or size mod 4 != 0 or
      offset > b.bytes or size > b.bytes-offset: problem("Invalid aligned buffer region")

proc pushUniform*[T](b: Batch, slot: int, value: T) =
  ## supply parameters for a compute slot in this batch
  when not supportsCopyMem(T): {.error: "Uniform must be plain copyable data".}
  b.valid()
  if slot < 0 or slot >= 4 or sizeof(T) mod 16 != 0: problem("Uniform slot or std140 size is invalid")
  uniformRaw(b.p,slot.uint32,unsafeAddr value,sizeof(T).uint32)
  b.pushed.incl slot
proc dispatch*(b: Batch, k: Kernel, readOnly, readWrite: openArray[GpuBuffer],
               groups: array[3,int]) =
  ## record work without waiting for the gpu
  b.valid()
  if k == nil or k.p == nil or k.device != b.device: problem("Invalid compute pipeline")
  if readOnly.len != k.ro or readWrite.len != k.rw: problem("Compute buffer binding count mismatch")
  for i in 0..<k.uniforms:
    if i notin b.pushed: problem("Missing compute uniform slot " & $i)
  for n in groups:
    if n <= 0 or n.uint64 > high(uint32).uint64: problem("Invalid dispatch group count")
  var ro, rw: array[32,pointer]
  for i, buf in readOnly:
    buf.checkBuffer(b.device)
    ro[i] = buf.p
  for i, buf in readWrite:
    buf.checkBuffer(b.device)
    for other in readOnly:
      if buf == other: problem("A buffer cannot be both read-only and read-write in one pass")
    for j in 0..<i:
      if readWrite[j] == buf: problem("Duplicate read-write buffer")
    rw[i] = buf.p
  if k.sizeUniform:
    var sizes: array[32,uint32]
    for i, buf in readOnly: sizes[k.uniforms+i] = buf.bytes.uint32
    for i, buf in readWrite: sizes[k.uniforms+readOnly.len+i] = buf.bytes.uint32
    uniformRaw(b.p,k.uniforms.uint32,addr sizes,sizeof(sizes).uint32)
  ok(dispatchRaw(b.p,k.p,addr ro[0],readOnly.len.uint32,addr rw[0],readWrite.len.uint32,
                 groups[0].uint32,groups[1].uint32,groups[2].uint32),"Record compute pass")
proc dispatch*(k: Kernel, readOnly, readWrite: openArray[GpuBuffer], groups: array[3,int]) =
  ## submit without waiting, then use a read or an explicit fence to check completion
  if k == nil: problem("Invalid compute pipeline")
  let batch = k.device.beginBatch()
  try:
    batch.dispatch(k,readOnly,readWrite,groups)
    let fence = batch.submit()
    fence.close()
  finally: batch.close()

proc copyBuffer*(b: Batch, src, dst: GpuBuffer, sourceOffset, destOffset, bytes: int) =
  ## record a device copy using byte offsets
  b.valid()
  src.checkBuffer(b.device)
  dst.checkBuffer(b.device)
  if src == dst: problem("Copy requires distinct buffers")
  src.region(sourceOffset,bytes)
  dst.region(destOffset,bytes)
  ok(copyRaw(b.p,src.p,dst.p,sourceOffset.uint32,destOffset.uint32,bytes.uint32),"Copy GPU buffer")

proc upload*[T](b: Buffer[T], data: openArray[T], offset = 0) =
  ## copy host elements to device storage
  if b == nil or b.p == nil: problem("GPU buffer is closed")
  if offset < 0 or offset > b.count or data.len > b.count-offset: problem("Upload out of bounds")
  if data.len == 0: return
  let bytes = checkedSize(data.len*sizeof(T)).int
  b.region(offset*sizeof(T), bytes)
  let t = b.device.transferBuffer(bytes)
  try:
    t.write(data)
    let batch = b.device.beginBatch()
    try:
      ok(uploadRaw(batch.p,t.p,b.p,(offset*sizeof(T)).uint32,bytes.uint32),"Upload GPU buffer")
      let f = batch.submit()
      try: f.wait()
      finally: f.close()
    finally: batch.close()
  finally: t.close()
proc buffer*[T](d: GpuDevice, data: openArray[T]): Buffer[T] =
  ## create device storage for typed elements and close it before the device
  result = buffer[T](d,data.len)
  try: result.upload(data)
  except:
    result.close()
    raise

proc readAsync*[T](b: Buffer[T], offset = 0, count = -1): Readback[T] =
  ## queue a download and keep the ticket until the results are ready
  if b == nil or b.p == nil: problem("GPU buffer is closed")
  if offset < 0 or offset >= b.count: problem("Readback offset out of bounds")
  let n = if count == -1: b.count-offset else: count
  if offset < 0 or n <= 0 or offset > b.count or n > b.count-offset: problem("Readback out of bounds")
  let bytes = checkedSize(n*sizeof(T))
  let off = offset*sizeof(T)
  if off mod 4 != 0: problem("Readback offset must be 4-byte aligned")
  b.device.idleRecording()
  let p = checked(transferRaw(b.device.p,bytes,true),"Create download transfer")
  inc b.device.resources
  let t = TransferBuffer(p:p,device:b.device,bytes:bytes.int)
  var batch: Batch
  try:
    batch = b.device.beginBatch()
    ok(downloadRaw(batch.p,b.p,t.p,off.uint32,bytes),"Download GPU buffer")
    let f = batch.submit()
    result = Readback[T](transfer:t,fence:f,count:n)
  except:
    if batch != nil: batch.close()
    t.close()
    raise
proc ready*[T](r: Readback[T]): bool =
  ## check completion without blocking
  if r == nil: problem("Missing readback")
  r.fence.ready()
proc read*[T](r: Readback[T]): seq[T] =
  ## wait for the download and return a host copy
  if r == nil: problem("Missing readback")
  r.fence.wait()
  let t = r.transfer
  if t == nil or t.p == nil: problem("Readback is closed")
  let p = checked(mapRaw(t.device.p,t.p,false),"Map download transfer")
  try:
    result = newSeq[T](r.count)
    copyMem(addr result[0],p,r.count*sizeof(T))
  finally: unmapRaw(t.device.p,t.p)
proc close*[T](r: Readback[T]) =
  ## wait for any outstanding download before releasing the staging buffer
  if r == nil: return
  if r.fence != nil and r.fence.p != nil:
    # the device must finish writing before the host touches staging memory
    r.fence.wait()
    r.fence.close()
  r.transfer.close()
proc read*[T](b: Buffer[T], offset = 0, count = -1): seq[T] =
  ## wait for the download and return a host copy
  let ticket = b.readAsync(offset,count)
  try: result = ticket.read()
  finally: ticket.close()

proc groupsFor*(count, localSize: int): int =
  ## round up to include the final partial group
  if count <= 0 or localSize <= 0: problem("Work size and local size must be positive")
  1+(count-1) div localSize

converter asGpuBuffer*[T](b: Buffer[T]): GpuBuffer = GpuBuffer(b)

proc dispatch*[A: GpuBuffer, B: GpuBuffer](batch: Batch, k: Kernel,
    readOnly: openArray[A], readWrite: openArray[B], groups: array[3,int]) =
  ## record work without waiting for the gpu
  if readOnly.len > 32 or readWrite.len > 32: problem("Too many bindings")
  var ro, rw: array[32,GpuBuffer]
  for i, b in readOnly: ro[i] = b
  for i, b in readWrite: rw[i] = b
  batch.dispatch(k, ro.toOpenArray(0,readOnly.len-1), rw.toOpenArray(0,readWrite.len-1), groups)
proc dispatch*[A: GpuBuffer, B: GpuBuffer](k: Kernel,
    readOnly: openArray[A], readWrite: openArray[B], groups: array[3,int]) =
  ## submit without waiting, then use a read or an explicit fence to check completion
  if k == nil: problem("Invalid compute pipeline")
  let batch = k.device.beginBatch()
  try:
    batch.dispatch(k,readOnly,readWrite,groups)
    let f = batch.submit()
    f.close()
  finally: batch.close()

proc supports*(d: GpuDevice, format: ShaderFormat): bool =
  ## test one shader format against device support
  (d.shaderFormats() and fmt(format)) != 0

template withGpu*(device: untyped, body: untyped) =
  ## open a device and close it after the body. close child resources first.
  block:
    let device = initGpu()
    try: body
    finally: device.close()

proc deviceNameRaw(d: pointer): cstring {.importc:"fg_device_name", header:hdr.}
proc deviceName*(d: GpuDevice): string =
  ## read the selected adapter name
  d.valid()
  $deviceNameRaw(d.p)

proc uniformBuffer*[T](value: T): UniformBuffer[T] =
  ## prepare host parameters for a uniform slot
  when not supportsCopyMem(T): {.error: "Uniform data must be plain copyable".}
  if sizeof(T) mod 16 != 0: problem("Uniform data must have a std140 size divisible by 16")
  UniformBuffer[T](value:value)

proc pushUniform*[T](b: Batch, slot: int, value: UniformBuffer[T]) =
  ## supply parameters for a compute slot in this batch
  b.pushUniform(slot,value.value)

proc upload*(batch: Batch, transfer: TransferBuffer, dst: GpuBuffer,
             bytes: int, offset = 0) =
  ## record a copy from staging storage using byte offsets
  batch.valid()
  if transfer == nil or transfer.p == nil or transfer.device != batch.device:
    problem("Transfer buffer is closed or belongs to another device")
  dst.checkBuffer(batch.device)
  dst.region(offset,bytes)
  if bytes > transfer.bytes: problem("Transfer upload out of bounds")
  ok(uploadRaw(batch.p,transfer.p,dst.p,offset.uint32,bytes.uint32),"Record upload")

proc nativeDeviceHandle*(d: GpuDevice): pointer =
  ## borrowed native SDL_GPUDevice pointer for extensions.
  d.valid()
  d.p
proc nativeBatchHandle*(b: Batch): pointer =
  ## borrow the command buffer while recording
  b.valid()
  b.p
proc deviceOf*(b: Batch): GpuDevice =
  ## find the device that owns this recording
  b.valid()
  b.device
proc nativeBufferHandle*(b: GpuBuffer, d: GpuDevice): pointer =
  ## check ownership before borrowing device storage
  b.checkBuffer(d)
  b.p
proc retainGpuChild*(d: GpuDevice) =
  ## extension resource tracking. pair with releaseGpuChild.
  d.idleRecording()
  inc d.resources
proc releaseGpuChild*(d: GpuDevice) =
  ## balance a child registration when an extension closes
  d.idleRecording()
  if d.resources <= 0: problem("GPU resource accounting underflow")
  dec d.resources
proc requireIdleRecording*(d: GpuDevice) =
  ## reject changes while a batch is being recorded
  d.idleRecording()

proc driverCount(): cint {.importc:"SDL_GetNumGPUDrivers", header:"<SDL3/SDL_gpu.h>".}
proc driverAt(i: cint): cstring {.importc:"SDL_GetGPUDriver", header:"<SDL3/SDL_gpu.h>".}
proc supportsDriverRaw(format: uint32, driver: cstring): bool {.importc:"fg_supports_driver", header:hdr.}

proc gpuDrivers*(): seq[string] =
  ## names of backends compiled into SDL, not a list of physical adapters.
  for i in 0..<driverCount().int:
    let name = driverAt(i.cint)
    if name != nil: result.add $name

proc supportsDriver*(driver: string, format = defaultGpuFormat): bool =
  ## probe runtime support. this temporarily initializes SDL video.
  supportsDriverRaw(fmt(format),if driver.len == 0: nil else: driver.cstring)

template withGpuResource*(name, create, body: untyped) =
  ## close one owned resource on every exit, leaving waits to the caller
  block:
    let name = create
    try: body
    finally: close(name)
