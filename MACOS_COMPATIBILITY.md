# macOS compatibility

Fig discovers SDL3 and SDL3_ttf through pkg-config on macOS. When those files are unavailable it looks up Homebrew prefixes, including the standard Apple Silicon and Intel locations. Linux and Windows build flags remain unchanged.

Simple now sets SDL logical presentation to the window's point dimensions and updates it on resize. SDL scales the canvas to the backing pixels. Mouse motion and button events for logical renderers pass through SDL's coordinate conversion before Fig exposes them. This keeps drawing, text, textures, clipping and UI hit testing in the same coordinate space. Core renderers retain their existing default until logical presentation is enabled.

See [SDL logical presentation](https://wiki.libsdl.org/SDL3/SDL_SetRenderLogicalPresentation) and [event conversion](https://wiki.libsdl.org/SDL3/SDL_ConvertEventToRenderCoordinates).

## Verification

Linux passed 85 tests with GPU tests enabled. The three new logical presentation tests also passed with AddressSanitizer and leak detection using SDL's dummy video driver. Offscreen OpenGL reported 384 bytes of leaks in unknown native modules during a separate sanitizer run. A resized offscreen OpenGL readback did not match the expected texture position. The deterministic pixel tests use SDL's software renderer.

The macOS dependency branch passed Nim checks with simulated Homebrew discovery on Linux. The automated runs above did not cover native macOS compilation, Retina rendering, physical input or Metal. The user reported running Eden successfully on Apple Silicon after the compatibility changes. Windows VM results are in [the Windows report](WINDOWS_COMPATIBILITY.md). The macOS workflow is configured for native smoke tests and has not run on a hosted runner.

On an Apple Silicon Mac, run `nim c --path:src -r tests/dpi.nim` and `nim c --path:src -r tests/simple_api.nim` from the checkout. Then verify a visible game on Retina and external displays, including resizing, text, textures and UI dragging.
