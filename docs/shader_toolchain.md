# Shader toolchain

The included GLSL sources and compiled SPIR-V fixtures live in `phase3/shaders`. Examples run from the repository root without a compiler. Linux uses Vulkan. Apple Silicon uses the MSL sidecars described in [macOS setup](macos.md).

## Rebuild

Install glslangValidator and SPIRV-Tools using your platform's normal package manager. Then run

```sh
python3 phase3/compile_shaders.py
```

The script compiles each GLSL source for Vulkan 1.0, validates the result with `spirv-val` and copies the bundled fullscreen/effect binaries into the package assets. Compiler versions may produce different valid binaries. Inspect changes before committing regenerated files.

## Layout

SDL GPU defines binding order. For compute SPIR-V, set 0 contains read-only resources, set 1 read-write resources and set 2 uniforms. The examples use only storage buffers and uniform blocks. Local workgroup dimensions supplied to `loadComputeShader` must match the shader.

For graphics SPIR-V, vertex resources use sets 0 and 1, and fragment resources use sets 2 and 3. The examples use storage buffers in vertex set 0, uniforms in sets 1 or 3, and sampled textures in set 2. Binding counts and entry points are explicit. Uniform blocks use std140. Storage blocks use the layout declared by the shader, typically std430.

## Debugging

Compiler and validator errors are printed directly and cause the script to fail. Check that shader resource counts and local dimensions match the host code. Check device support and backend with `supports` and `backend`. Enable `initGpu(debug=true)` for SDL validation where available.

Fig does not compile shaders at runtime or infer uniform names. SDL_shadercross can be used separately to produce other backend formats, but the graphics API also accepts explicit MSL and other SDL-supported formats. Compute accepts explicit SDL-supported formats when supplied by the caller.

## Minimal shader check

After rebuilding, load a known pipeline to check the binary on the selected device.

~~~nim
import fig/gpu
import fig/shaders

proc main() =
  let device = initGpu()
  defer: device.close()
  let pipeline = device.loadGraphicsPipeline("phase3/shaders/fullscreen.vert.spv",
    "phase3/shaders/gradient.frag.spv")
  defer: pipeline.close()
  echo "Shader pipeline created"
main()
~~~

Close the pipeline before its device. Invalid binaries or unsupported formats raise `GpuError`. Pipeline creation is expensive, so reuse it. The bundled SPIR-V path was verified with Vulkan on Linux. Metal uses MSL source or metallib. Other backends require their own compatible shader binaries and validation.
