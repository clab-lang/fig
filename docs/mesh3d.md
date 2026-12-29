# Fig 3D

`fig/mesh3d` draws lit, depth-tested triangle meshes into a `RenderTarget`. It needs a
SPIR-V capable GPU device. Vulkan is the tested path. `fig/math3d` (vectors, matrices,
camera, picking ray) has no SDL dependency.

```nim
import fig
import fig/[gpu, shaders, mesh3d]

var renderer: Renderer3D
var target: RenderTarget
var cube: Mesh
gpuGame(800, 600, "Cube"):
  if renderer == nil:
    renderer = gpuDevice.renderer3D()
    target = gpuDevice.renderTarget(800, 600)
    cube = gpuDevice.mesh(cubeVertices())
    onGameClose(proc() =
      cube.close()
      target.close()
      renderer.close())
  renderer.render(target, initCamera3D(vec3(3, 3, 4)),
    [Item3D(mesh: cube, model: identity(), color: [1'f32, 0.5, 0.2, 1])])
  window.drawTarget(target, 0, 0, 800, 600)
```

Meshes come from `cubeVertices()`, `sphereVertices()`, `parseObj(text)` or your own
triangle list (counter clockwise triangles face outward). There is one directional
light (`lightDirection`, `ambient`). Textures, shadows and transparency sorting are not
implemented. Close meshes, targets and renderers before their device.

Rebuild the shaders after editing them:

```sh
cd src/fig/shader_assets
glslangValidator -V mesh.vert -o mesh.vert.spv
glslangValidator -V mesh.frag -o mesh.frag.spv
```
