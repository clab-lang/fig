# Fig Phase IV report

**Keep Fig at 0.4.0 for local preview testing.** The single-window Linux path works offscreen, and a fresh local install can run a game. Before promising v1.0, confirm the platform matrix, test physical interaction and run the proposed CI job. [Release checklist](RELEASE_READINESS.md)

## What changed

- [Readability inventory](READABILITY_AUDIT.md) covers 110 Nim files, 16 GLSL files and six native library bridges. The pass combined source inspection with mechanical checks and edits. It added explanations for public operations, resource lifetimes, rasterization, mask packing, shader indexing and readback. Private SDL declarations keep their native names. The original 73 tests and 19 HTML builds passed before architectural changes.
- [API audit](API_AUDIT.md) describes bounds failures in mask and GPU arithmetic, missing readback validation and accidental slider changes. Regression tests now cover these cases. Widgets can start their own frame and ignore a change result. Explicit contexts remain available. Scoped GPU resources close even on exceptions.
- SDL 3.4 allows a GPU renderer to use a supplied device and wrap its textures. The [showcase](examples/phase3/particle_showcase.nim) computes positions, draws particles and filters a scene on the GPU. It draws that scene beside the controls in one window. The existing renderer remains the ordinary game default. No particle or image readback is needed for presentation.
- A new exception test caught a dangling frame-local cleanup reference in the first unified loop. Giving the GPU loop a procedure scope keeps captured values alive. The fixture now propagates the original exception and verifies shutdown. Use persistent state for callbacks in ordinary top-level games.
- [Ten lessons](docs/lessons.md) progress from the first window through programmable rendering. See the [beginner guide](BEGINNER_GUIDE.md), [API](docs/api.md) and [installation instructions](docs/installation.md).

## Verification

Linux x86-64 with Nim 2.4.2, SDL 3.4.22 and SDL3_ttf 3.2.2. Offscreen OpenGL used the RX 580. Vulkan used the RX 9060. RADV printed a testing-only conformance warning. Tests used dummy audio.

| Check | Result |
|---|---|
| Release and AddressSanitizer | 82 tests in 16 programs passed in each run, zero failures or skips |
| Mapped coverage | 2,934/3,266 Nim lines (89.8%) and 355/378 C and header lines (93.9%) via gcov |
| Documentation | 60 Nim programs compiled and ran, including two repaired Markdown fences. HTML built for 19 modules |
| Examples and shader tools | Six Phase III examples passed offscreen. Recompiled and validated all 16 shader binaries with no binary differences |
| Stress | One million simulation updates, 1,000 GPU submissions with periodic readback, 100 window lifetimes and 1,000 texture creations |
| Stability | 5,401 ticks over 90.017 seconds. Sampled RSS stayed at 9,456 KiB. The run exercised sprites, spatial queries and surface cleanup |
| Installation | Nimble check, two temporary installs, installed listing, default package lookup, UI game and GPU effects passed |

The numerical suite compared vectors, scaling, ReLU, matrices, reductions, particles and cellular automata with CPU results. GPU tests included partial workgroups, 3D dispatch, repeated passes and asynchronous downloads. Pixel fixtures covered effects, clipping, camera transforms and presentation. The combined test also executed text and UI drawing. It did not evaluate visual quality. GPU sanitizer runs disabled leak detection for driver allocations. CPU runs kept it enabled. Coverage uses generated C mappings and excludes unmapped lines.

## Performance

[Measurements and comparisons](PERFORMANCE_FINAL.md) include the original and repeated runs. The first Simple versus Core run exceeded 5% for input, fixed steps, cache hits and loading. After separating cache misses and inlining the simulation wrapper, the highest median overhead was 4.96% for caching versus Phase II’s historical 3.4% maximum. All eleven paired allocation counts and requested byte totals matched the rebuilt Phase II baseline. The margin is small and the process ranges overlap.

The 10,000-widget case fell from 37.28 to 36.49 ms after replacing duplicate caption string keys with packed colors. Ten widgets rose 1.88%. The empty frame was 9.72% slower than historical Phase III but faster than the paired Phase II process. At 1080p glow rose 6.41% from Phase III. These short samples do not establish causation. Avoid rebuilding pipelines every frame or downloading intermediate data. ReLU first favored persistent device buffers at 100,000 elements in this run. At one million, CPU took 0.568 ms, persistent GPU 0.066 ms and GPU with transfers 4.408 ms.

## Remaining limits

Windows, macOS, Metal, D3D12, hosted CI, physical high-DPI presentation, clipboard, IME and controller hardware remain unverified for this revision. The combined renderer needs SDL 3.4. Effects operate on explicit targets. Ordinary Simple draws are not automatically post-processed. Shader metadata is caller supplied. Multi-window input state is limited, and the portable path lacks GPU memory accounting and native timestamps. The stability run is a short host-side check. A sustained combined GPU and desktop soak remains outstanding.

[Raw evidence](phase4/raw/) · [Reproduction](phase4/README.md) · [Changelog](CHANGELOG.md)
