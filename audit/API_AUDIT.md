# API and documentation audit

The public entry point is `import fig`. The source exports the lifecycle, display, color, event, geometry, drawing, image, timing, sprite and media modules. The [inventory](raw/inventory.json) records 149 public callable declarations and 121 distinct names. Overloads and operators are counted separately. Internal native bindings and ownership helpers are excluded. The inventory is a source scan, so it is useful for review rather than a compiler-generated exhaustive type checker.

## Verification

The documentation check compiled 28 standalone programs, including 10 examples transcribed from the original guide, 13 repository examples, two complete Markdown examples and three diagnostic tools. It smoke-ran 22 noninteractive programs. Interactive Markdown examples and tools were compiled only. The copied guide programs are in `doc_examples/`. Fragmentary snippets without an import are not standalone programs and are excluded. See [per-program results](raw/doc-check.json).

The API guide was checked against exported names and the implementation. The display guide describes ownership and capture, the event guide distinguishes raw events from normalized gamepad axes, and the media guide states WAV-only playback and per-voice memory use. The sprite guide now explains fractional bounds and conservative spatial candidates. The historical phase verification record is marked as historical.

## Behavior and constraints

- Initialize on the main thread. Close textures before their owning window, and close resources before shutdown. Closing a resource twice is supported. Closing a window with live textures and shutting down with live resources raise FigError.
- A pixel view is valid only inside its withPixels block. Do not retain or copy it. Cleanup runs on exceptions.
- Surface rotation uses nearest-neighbor sampling and degrees. Vector rotation uses radians. Image saving supports PNG, JPEG and BMP.
- Sprite bounds round outward to integer coordinates. Sprite collision uses floating-point extents. Spatial queries use integer bounds and can return conservative candidates. Rebuild after movement.
- Audio loads WAV into memory and copies playback data per voice. MusicPlayer is a replaceable voice. Cache frequently rendered text, since drawText creates temporary surfaces and textures.
- Gamepad discovery and typed events are tested. Physical controller input is unverified. Unicode rendering depends on the supplied font and its glyph coverage.

## Maintenance

The documentation guide is a categorized overview, not an exhaustive signature reference. The generated [callable signature catalog](PUBLIC_API.md) lists the source declarations and overloads. Type fields and enum values remain in the module declarations. Further work includes generated API reference documentation and explicit platform-specific high-DPI guidance.
