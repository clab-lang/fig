# Changelog

## 0.4.1 · local release candidate

- Discover SDL3 and SDL3_ttf automatically on macOS and align logical drawing with pointer coordinates on HiDPI displays.
- Synchronize Windows Vulkan compute submissions and readbacks to prevent incorrect results under repeated workloads.
- Add Windows display, lifecycle and SDL handle diagnostics. Document the SDL 3.4.22 hotplug event leak.
- Verify native Windows installation, virtual audio, software Vulkan, display scaling and examples.
- Make compute example cleanup safe if a later allocation or shader load fails.

## 0.4.0 · local candidate

- Use controls directly inside a game or keep an explicit UI context.
- Combine GPU particles, effects, text and controls in one SDL 3.4 window.
- Add scoped GPU cleanup, range checks and automatic UI cleanup.
- Fix accidental slider changes on unrelated mouse releases.
- Reduce text cache key construction and document ownership throughout the library.

## 0.3.0

- Add optional immediate-mode controls, graphs and themes.
- Add device buffers, compute passes, graphics pipelines and built-in effects.
- Include Vulkan shader examples and numerical reference tests.

## 0.2.0

- Add managed game loops, contextual drawing and input, and cached assets and text.
- Add optional cameras, debug tools, seeded math helpers and simulation clocks.
- Retain the explicit Core API and bundle the licensed Noto Sans default font.

## 0.1.0 release candidate

- Add SDL3 lifecycle, windows, CPU surfaces and renderer-owned textures.
- Add typed events, keyboard and mouse state, gamepad access and text input.
- Add geometry, immediate drawing, image codecs and transformations.
- Add clocks, fixed steps, timers, optional sprite groups, masks and spatial queries.
- Add WAV voices, music controls, SDL3_ttf text rendering and examples.
- Add automated tests, stress checks, benchmarks and installation documentation.
