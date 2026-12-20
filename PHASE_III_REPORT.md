# Fig Phase III report

## Implementation

Optional `fig/ui` provides immediate-mode controls, layouts, text editing, graphs and themes. `fig/gpu` provides SDL GPU device discovery, typed storage buffers, reusable transfers, compute pipelines, batches, fences and asynchronous readback. `fig/shaders` provides explicit graphics pipelines, RGBA8 render targets, samplers, scissoring, uploads, fullscreen effects and GPU windows. The particle showcase uses GPU compute output directly in a vertex shader.

The existing Simple and Core APIs remain available. GPU and UI initialization are opt-in. The showcase uses separate control and GPU output windows because SDL renderer and GPU swapchain ownership cannot be shared.

## Verification

Release passed 73 tests and AddressSanitizer passed 73 across 16 programs each, with 0 failed or skipped tests. GPU sanitizer runs disable leak detection for driver allocations. Other sanitizer runs enable it. 43 documentation examples and 6 standalone examples compiled and ran. The isolated Nimble install verified bundled shader assets and module loading.

CPU references validate vector addition, scaling, ReLU, matrix multiplication, reduction, particles and cellular automata, including partial workgroups. Tests also cover 3D dispatch, repeated passes, asynchronous reads, resource lifetime, UI interaction and clipping, rendered pixels, scissoring, GPU window resize and compute-to-render camera transforms.

Mapped Nim coverage is 2572 of 2865 lines (89.8%). This is gcov's generated-C source mapping, including template expansions and excluding uninstrumented lines.

## Measurements

See [GPU benchmarks](GPU_BENCHMARKS.md), [UI benchmarks](UI_BENCHMARKS.md), [shader benchmarks](SHADER_BENCHMARKS.md) and [regression results](PHASE_III_REGRESSION.md). GPU timings include completion waits. The CPU/GPU crossover is workload specific. Transfer overhead can outweigh compute savings.

Tested hardware was AMD Radeon RX 9060 through Vulkan/RADV on Linux, SDL 3.4.22 and Nim 2.4.2. Vulkan enumeration also reported RX 580 and llvmpipe. SDL selected the RX 9060 for the measured device. The offscreen video driver allowed compute and swapchain tests without a desktop.

## Limitations and technical debt

- D3D12, Metal, Windows and macOS are unverified. Graphics currently accepts SPIR-V only. Compute accepts caller-supplied SDL-supported formats.
- Physical desktop presentation, IME composition, clipboard behavior and controller hardware need manual verification. Offscreen swapchain testing does not establish display pacing.
- SDL does not expose a portable physical-adapter selector, GPU timestamps or GPU memory accounting through this path. Timing includes host submission and fence waits.
- Shader binding counts and local sizes are explicit metadata. Full shader reflection is not implemented. Uniform blocks require matching layout.
- GPU rendering does not yet reproduce all Simple shapes, text and UI in one GPU window. The explicit pipeline path uses triangle lists and vertex storage buffers without configurable depth or vertex attributes.
- GPU resources require explicit cleanup before device shutdown. Close GPU devices before shutting down a surrounding Fig session.

## Source size

The library contains 3,102 physical Nim lines across 19 files. Native C and header files contain 515 lines across 6 files. Tests contain 1,258 lines across 16 Nim files. Counts include blank lines and comments and exclude vendored code, fixtures and generated output.

## Reproduction

See [Phase III instructions](phase3/README.md). Raw measurements and test summaries are in [phase3/raw](phase3/raw/).
