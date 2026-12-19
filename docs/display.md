# Display and surfaces

Call initialize() on the main thread before creating resources. Close textures before closing their window. Close all resources before shutdown(). ORC also releases resources when their last reference goes out of scope. Explicit close is useful for deterministic shutdown.

setMode(width, height, title) creates a resizable window and renderer. Window size is in window coordinates. pixelSize reports physical pixels. setLogicalSize enables letterboxing and accepts (0, 0) to disable it. VSync support depends on the renderer.

Surfaces hold CPU pixels in RGBA byte order. Textures belong to one window renderer and are intended for repeated drawing. Surface blits copy pixels and respect the destination clip. Set surface alpha to enable alpha blending when blitting.

capture reads the current renderer target into a new CPU surface. Call it before flip and close the returned surface. Readback can be expensive.
