# Apple Silicon macOS

Use a native ARM64 terminal and Nim 2 or newer. Install Xcode or the Command Line Tools, then install the dependencies with Homebrew.

~~~sh
xcode-select --install
brew install nim pkgconf sdl3 sdl3_ttf
uname -m
nim --version
pkg-config --modversion sdl3 sdl3-ttf
~~~

The architecture should be `arm64`. Fig obtains SDL include and library paths from pkg-config on macOS. Keep the Homebrew environment available in the terminal used to compile.

From a Fig checkout, install with Nimble.

~~~sh
nimble install -y
~~~

In a separate directory, save this as `hello.nim` and run `nim c -r hello.nim`.

~~~nim
import fig

game(800, 600, "Hello Fig"):
  background Black
  circle(400, 300, 20, Red)
~~~

Close the window to exit. For a source checkout without installing, use `nim c --path:src -r hello.nim` from the checkout root.

## Retina and input

Window sizes and pointer coordinates use window coordinates. Use `window.pixelSize()` when you need the physical drawable size. Resizing changes the window size. If you set a logical presentation size, convert window coordinates with SDL's render-coordinate conversion before interpreting them as logical coordinates.

## GPU and Metal

On macOS, `initGpu()` requests Metal shader source by default. Check the selected driver with `device.backend()`. SDL compiles MSL when creating the pipeline. The built-in effects are included in the package and require no shader tools at runtime.

The checkout's Phase III shaders include MSL sidecars. On Metal, file-based shader loaders use the corresponding `.msl` file when SPIR-V is unavailable. Keep both files alongside each other. Custom MSL can be supplied explicitly with `format=metalSource` and the correct entry point. Graphics pipelines accept the same format argument. SDL's resource binding order applies. See [shader toolchain](shader_toolchain.md).

To regenerate the sidecars, install glslang, SPIRV-Tools, SPIRV-Cross and the [SDL_shadercross CLI](https://github.com/libsdl-org/SDL_shadercross), then run

~~~sh
python3 phase3/compile_shaders.py
python3 phase5/prepare_metal.py --translate
~~~

The preparation step reserves a uniform for buffer sizes used by the bundled compute shaders. Fig supplies it automatically for these generated files.

## Troubleshooting

- If SDL headers are missing, check `pkg-config --cflags sdl3 sdl3-ttf` and ensure the compiler and Homebrew are both ARM64.
- If the GPU device fails, check SDL's error and use a graphical desktop session. The dummy video driver cannot create a Metal device.
- If a custom shader fails, check the MSL entry point and SDL's buffer, texture and sampler binding order.
- If audio is silent, check the selected macOS output device and volume. Dummy audio drivers produce no audible output.

Apple Silicon is the target of this validation. Intel macOS and Windows remain unverified.
