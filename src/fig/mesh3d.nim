## optional 3D: lit, depth-tested meshes drawn into a render target.
## requires a SPIR-V capable GPU device (Vulkan is the tested path).
import std/[math, os, strutils]
import ./[gpu, shaders, math3d]
export math3d

const meshDir = currentSourcePath().parentDir
{.passC: "-I\"" & meshDir & "\"".}
const hdr = "mesh_bridge.h"
const vertexBytes = staticRead(meshDir / "shader_assets" / "mesh.vert.spv")
const fragmentBytes = staticRead(meshDir / "shader_assets" / "mesh.frag.spv")

type
  Vertex* = object
    position*, normal*: Vec3
  Mesh* = ref object
    p: pointer
    device: GpuDevice
    count: int
  Item3D* = object
    mesh*: Mesh
    model*: Mat4
    color*: array[4, float32]
  Renderer3D* = ref object
    device: GpuDevice
    pipeline, depth: pointer
    w, h: int
    lightDirection*: Vec3      ## points from surfaces toward the light
    ambient*: float32

proc shaderRaw(d,code: pointer, size: csize_t, entry: cstring, fragment: bool,
               samplers,storage,uniforms: uint32): pointer
  {.importc:"fs_shader", header:"shader_bridge.h".}
proc releaseShader(d,p: pointer) {.importc:"SDL_ReleaseGPUShader", header:"<SDL3/SDL_gpu.h>".}
proc releaseTexture(d,p: pointer) {.importc:"SDL_ReleaseGPUTexture", header:"<SDL3/SDL_gpu.h>".}
proc releaseBuffer(d,p: pointer) {.importc:"SDL_ReleaseGPUBuffer", header:"<SDL3/SDL_gpu.h>".}
proc releasePipeline(d,p: pointer) {.importc:"SDL_ReleaseGPUGraphicsPipeline", header:"<SDL3/SDL_gpu.h>".}
proc endPass(pass: pointer) {.importc:"SDL_EndGPURenderPass", header:"<SDL3/SDL_gpu.h>".}
proc pipelineRaw(d,vs,fs: pointer): pointer {.importc:"fm_pipeline", header:hdr.}
proc depthRaw(d: pointer, w,h: uint32): pointer {.importc:"fm_depth", header:hdr.}
proc verticesRaw(d,data: pointer, bytes: uint32): pointer {.importc:"fm_vertices", header:hdr.}
proc beginRaw(cmd,target,depth: pointer, r,g,b,a: float32): pointer {.importc:"fm_begin", header:hdr.}
proc drawRaw(cmd,pass,pipeline,vertices: pointer, count: uint32, transform,surface: pointer)
  {.importc:"fm_draw", header:hdr.}
proc errorRaw(): cstring {.importc:"SDL_GetError", header:"<SDL3/SDL.h>".}

proc problem(message: string) {.noreturn.} = raise newException(GpuError, message)
proc checked(p: pointer, operation: string): pointer =
  if p == nil: problem(operation & ": " & $errorRaw())
  p

proc mesh*(d: GpuDevice, vertices: openArray[Vertex]): Mesh =
  ## upload a triangle list. counter clockwise triangles face outward.
  d.requireIdleRecording()
  if vertices.len == 0 or vertices.len mod 3 != 0 or vertices.len > 3_000_000:
    problem("A mesh needs a whole number of triangles (at most one million)")
  let p = checked(verticesRaw(d.nativeDeviceHandle(), unsafeAddr vertices[0],
                  uint32(vertices.len * sizeof(Vertex))), "Upload mesh")
  d.retainGpuChild()
  Mesh(p: p, device: d, count: vertices.len)

proc close*(m: Mesh) =
  if m == nil or m.p == nil: return
  m.device.requireIdleRecording()
  releaseBuffer(m.device.nativeDeviceHandle(), m.p)
  m.p = nil
  m.device.releaseGpuChild()

proc triangle(result: var seq[Vertex], a, b, c: Vec3) =
  let n = (b-a).cross(c-a).normalized
  for p in [a, b, c]: result.add Vertex(position: p, normal: n)

proc cubeVertices*(): seq[Vertex] =
  ## a unit cube centred on the origin
  for axis in 0..2:
    for face in [-0.5'f32, 0.5'f32]:
      let side = face      # a local the helper below may capture
      proc corner(u, v: float32): Vec3 =
        case axis
        of 0: vec3(side, u, v)
        of 1: vec3(v, side, u)
        else: vec3(u, v, side)
      let q = [corner(-0.5,-0.5), corner(0.5,-0.5), corner(0.5,0.5), corner(-0.5,0.5)]
      if side > 0:
        result.triangle(q[0], q[1], q[2]); result.triangle(q[0], q[2], q[3])
      else:
        result.triangle(q[0], q[2], q[1]); result.triangle(q[0], q[3], q[2])

proc sphereVertices*(slices = 32, stacks = 18): seq[Vertex] =
  ## a sphere of diameter one with smooth normals
  proc at(i, j: int): Vertex =
    let theta = PI * j.float / stacks.float
    let phi = 2 * PI * i.float / slices.float
    let n = vec3(sin(theta)*cos(phi), cos(theta), -sin(theta)*sin(phi))
    Vertex(position: n * 0.5, normal: n)
  for j in 0..<stacks:
    for i in 0..<slices:
      if j != 0: result.add [at(i,j), at(i,j+1), at(i+1,j)]
      if j != stacks-1: result.add [at(i+1,j), at(i,j+1), at(i+1,j+1)]

proc parseObj*(text: string): seq[Vertex] =
  ## read positions, normals and polygon faces from Wavefront OBJ text.
  ## materials and texture coordinates are ignored.
  var positions, normals: seq[Vec3]
  proc pick(list: seq[Vec3], token: string): Vec3 =
    var i = parseInt(token)
    i = if i < 0: list.len + i else: i - 1     # negative counts from the end
    if i notin 0..<list.len: raise newException(ValueError, "OBJ index out of range")
    list[i]
  for line in text.splitLines:
    let f = line.splitWhitespace
    if f.len == 0: continue
    case f[0]
    of "v", "vn":
      if f.len < 4: raise newException(ValueError, "Short OBJ vertex")
      let v = vec3(parseFloat(f[1]), parseFloat(f[2]), parseFloat(f[3]))
      if f[0] == "v": positions.add v else: normals.add v
    of "f":
      var face: seq[Vertex]
      var smooth = true
      for token in f[1..^1]:
        let parts = token.split('/')
        var vertex = Vertex(position: positions.pick(parts[0]))
        if parts.len > 2 and parts[2].len > 0: vertex.normal = normals.pick(parts[2])
        else: smooth = false
        face.add vertex
      for i in 2..<face.len:        # fan triangulation
        if smooth: result.add [face[0], face[i-1], face[i]]
        else: result.triangle(face[0].position, face[i-1].position, face[i].position)
    else: discard

proc renderer3D*(d: GpuDevice): Renderer3D =
  ## build the lit mesh pipeline
  d.requireIdleRecording()
  if not d.supports(spirv): problem("3D rendering currently requires SPIR-V")
  let dev = d.nativeDeviceHandle()
  let (vertexCode, fragmentCode) = (vertexBytes, fragmentBytes)   # addressable copies
  let vs = checked(shaderRaw(dev, unsafeAddr vertexCode[0], vertexCode.len.csize_t,
                   "main", false, 0, 0, 1), "Create vertex shader")
  defer: releaseShader(dev, vs)
  let fs = checked(shaderRaw(dev, unsafeAddr fragmentCode[0], fragmentCode.len.csize_t,
                   "main", true, 0, 0, 1), "Create fragment shader")
  defer: releaseShader(dev, fs)
  let p = checked(pipelineRaw(dev, vs, fs), "Create mesh pipeline")
  d.retainGpuChild()
  Renderer3D(device: d, pipeline: p, lightDirection: vec3(0.4, 1, 0.6), ambient: 0.3)

proc close*(r: Renderer3D) =
  if r == nil or r.pipeline == nil: return
  r.device.requireIdleRecording()
  let dev = r.device.nativeDeviceHandle()
  if r.depth != nil: releaseTexture(dev, r.depth)
  releasePipeline(dev, r.pipeline)
  r.depth = nil
  r.pipeline = nil
  r.device.releaseGpuChild()

proc render*(r: Renderer3D, target: RenderTarget, camera: Camera3D,
             items: openArray[Item3D], background = [0'f32, 0, 0, 1]) =
  ## clear the target and draw every item, then submit without waiting
  if r == nil or r.pipeline == nil: problem("3D renderer is closed")
  let d = r.device
  d.requireIdleRecording()
  let (w, h) = target.size()
  let dev = d.nativeDeviceHandle()
  if r.depth == nil or r.w != w or r.h != h:
    if r.depth != nil: releaseTexture(dev, r.depth)
    r.depth = checked(depthRaw(dev, w.uint32, h.uint32), "Create depth buffer")
    (r.w, r.h) = (w, h)
  for item in items:
    if item.mesh == nil or item.mesh.p == nil or item.mesh.device != d:
      problem("Mesh is closed or belongs to another device")
  let targetHandle = target.nativeTargetHandle(d)
  let viewProjection = camera.projection(w.float32 / h.float32) * camera.view
  let batch = d.beginBatch()
  try:
    let cmd = batch.nativeBatchHandle()
    let pass = checked(beginRaw(cmd, targetHandle, r.depth, background[0],
                       background[1], background[2], background[3]), "Begin 3D pass")
    let light = r.lightDirection.normalized
    for item in items:
      var transform = [viewProjection * item.model, item.model]
      var surface = [item.color[0], item.color[1], item.color[2], item.color[3],
                     light.x, light.y, light.z, r.ambient]
      drawRaw(cmd, pass, r.pipeline, item.mesh.p, item.mesh.count.uint32,
              addr transform, addr surface)
    endPass(pass)
    batch.submit().close()
  finally: batch.close()
