# Release readiness

**Fig 0.4.1 is prepared as a local release candidate.** The verified Linux path is usable. A stable 1.0 promise would include API and platform commitments that still need decisions and tests. No publication or tag was created.

## Packaging

- The Nimble manifest declares Nim 2 or newer, MIT licensing and a source directory containing Nim modules, C bridges, headers, the font, notices and SPIR-V assets. The tested compiler was 2.4.2. The declared minimum needs a separate build.
- The host must provide the SDL3 and SDL3_ttf development packages, C compiler and linker. Use SDL 3.4+ for the shared renderer. Shipped effects use SPIR-V. The separate sample programs and shader sources live in the checkout.
- Nimble validation passed. In a temporary home, local installation and installed-package listing succeeded. A separate program compiled and ran with ordinary Nim package lookup. Another isolated installation built the GPU modules and created effects. Nimble fetched its public package index in the empty home despite its offline flag. An air-gapped first install remains unverified.
- [License](LICENSE) and [attribution](THIRD_PARTY.md) cover Fig, SDL, SDL_ttf, stb and Noto Sans. Keep the font license and codec notices with redistributions. Check native dependency notices for any distributed binary build.
- [Changelog](CHANGELOG.md) records the compatibility changes for 0.4.1. The [Linux CI workflow](.github/workflows/linux.yml) covers default tests and a clean installation. It has not run on a hosted runner. Its rolling dependencies are unpinned. GPU tests and sanitizers require the separate [verification procedure](phase4/README.md).

## Before 1.0

1. Run hosted CI, test the minimum Nim and SDL versions and pin a reproducible build environment. Verify installation without a package index.
2. Decide which systems and shader formats receive support. Repeat native macOS verification and physical Windows hardware tests before making broader claims. Confirm behavior on a conformant Vulkan driver and another device.
3. Test desktop resizing, high DPI, focus, clipboard, IME and physical gamepads. Soak the combined renderer under repeated resizing and monitor GPU allocations with driver tools.
4. Review shader layout validation, multi-window input and cleanup rules. Stabilize the public extension hooks and document compatibility guarantees. Recheck the narrow overhead margin on a second machine.

[Installation](docs/installation.md) · [Phase IV report](PHASE_IV_REPORT.md) · [Performance](PERFORMANCE_FINAL.md)

## Compatibility evidence

See [Windows verification](WINDOWS_COMPATIBILITY.md), [SDL handle diagnosis](SDL_WINDOWS_HANDLES.md) and [macOS notes](MACOS_COMPATIBILITY.md). Physical GPU performance, physical audio output and alternate physical display resolutions are unverified. Release publication requires approval.
