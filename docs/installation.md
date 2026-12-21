# Install Fig locally

For Apple Silicon, follow the [macOS installation guide](macos.md).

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
