# Install Fig locally

Use Nim 2 with Nimble, a C compiler, SDL3 and SDL3_ttf development files. The tested Linux versions are Nim 2.4.2, SDL 3.4.22 and SDL3_ttf 3.2.2. Use SDL 3.4 or later for the combined GPU window. The included shaders need a Vulkan driver with SPIR-V support. Ordinary drawing needs no shader compiler.

From the checkout, run

~~~sh
nim --version
pkg-config --modversion sdl3 sdl3-ttf
nimble install -y
nimble list -i
~~~

In a new folder save the following as `hello.nim` and run `nim c -r hello.nim`. Close the window to exit.

~~~nim
import fig

game(480, 320, "Hello"):
  background Black
  text("Fig is running", 32, 32, White)
~~~

Keep a checkout for example images and shader fixtures. The installed package embeds the default font and built-in effects. The [ten lessons](lessons.md) use paths relative to the checkout. For a local source build use `nim c --path:src -r hello.nim` there. See [troubleshooting](troubleshooting.md) if loading fails.

## macOS and Retina

Install `nim`, `sdl3` and `sdl3_ttf` with Homebrew. Fig discovers their compiler and linker flags through pkg-config or Homebrew’s installation paths. No manual flags are needed for standard Homebrew installations. Install dependencies for the same CPU architecture as Nim.

Simple games use window points as drawing units. SDL scales the logical canvas to the backing pixels and converts pointer events into the same units. Resizing updates the canvas dimensions. Core applications can call `window.setLogicalSize(w,h)` for a fixed canvas, or `setLogicalSize(0,0)` to disable it. With logical presentation enabled, mouse events use logical coordinates and may fall outside the canvas in letterboxed areas. Captures contain physical pixels of the current viewport.

Native macOS verification should be repeated on the target display. Run `nim c -r tests/dpi.nim` from the checkout, then open a Simple game on a Retina display. Check all four corners, text, texture edges, button clicks and dragging. Move the window between displays of different densities and resize it. Verify the same checks with the GPU showcase if using Metal. The automated tests use synthetic pointer events and a software renderer for pixel checks.

## Windows

Use matching 64-bit Nim, GCC, SDL3 and SDL3_ttf development libraries, for example from MSYS2 UCRT64. Make the UCRT64 bin directory available on PATH so Windows can find the SDL DLLs. See the [Windows verification report](../WINDOWS_COMPATIBILITY.md) for tested configurations. SDL 3.4.22 has a Windows hotplug handle leak during repeated initialization. See the [diagnosis](../SDL_WINDOWS_HANDLES.md) for details and a strict regression test.
