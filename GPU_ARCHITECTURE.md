# GPU architecture investigation

## Findings

The installed SDL 3.4.22 GPU API exposes Vulkan, D3D12 and Metal backends. The local Vulkan loader reports AMD Radeon RX 9060, RX 580 and llvmpipe. A native SDL probe with the offscreen video driver successfully created a Vulkan GPU device with SPIR-V support. Initializing SDL without video failed with “Video subsystem not initialized”. The dummy video driver also failed. A GPU device can compute without creating or claiming a window, but SDL still requires video initialization.

SDL's GPU API accepts backend-specific shader formats. Vulkan uses SPIR-V, D3D12 uses DXIL or DXBC and Metal uses metallib or supported source formats. The first implementation targets SPIR-V fixtures compiled by glslangValidator. Device selection in SDL is by driver and available formats, with a low-power preference available through properties. SDL does not expose a portable physical-adapter selector through this API. The chosen physical adapter is not assumed from Vulkan enumeration.

SDL commands are recorded into command buffers and submitted to the GPU queue. Copy and compute passes are distinct. SDL handles resource transitions between passes. Downloaded data is readable only after the submission fence signals. A fence is explicitly released. Buffers need usage flags matching their bindings. Compute read-only buffers occupy set 0 after sampled/storage textures, read-write buffers set 1, and uniforms set 2 for SPIR-V. Uniform bytes follow std140 and storage buffers follow the shader's declared layout.

## Design

Keep the existing SDL renderer and Simple/UI APIs unchanged for applications that do not import GPU modules. Use an independently owned SDL GPU device for compute and explicit GPU render passes. Never pass an SDL renderer texture to the GPU API. A GPU window must be claimed by the GPU device and cannot also be owned by the existing SDL renderer.

A shared SDL renderer/GPU texture shortcut was rejected because SDL does not provide that interoperability. A CPU readback bridge would add hidden transfers and is unsuitable for the particle path. Explicit GPU render targets and storage-buffer bindings can instead consume compute results on the same device. The initial shader API uses explicit binding layouts and SPIR-V metadata supplied by the caller.

## Sources

The installed SDL_gpu.h documents the exact API, binding layouts, pass order, cycling and synchronization for the tested SDL version. See also [SDL GPU documentation](https://wiki.libsdl.org/SDL3/CategoryGPU). Hardware selection, native display presentation and other operating systems require separate verification.

## Phase IV revision

The earlier finding about interoperability was too broad. SDL 3.4 provides a supported path via `SDL_CreateGPURenderer` and `SDL_PROP_TEXTURE_CREATE_GPU_TEXTURE_POINTER`. The Simple renderer still owns presentation. Fig checks the renderer device before wrapping a GPU image. The native texture remains owned by the render target. The wrapper is destroyed first. No second swapchain claim or pixel download is needed.

The independent `gpuWindow` path still owns a swapchain directly. Arbitrary existing SDL renderers cannot import Fig targets through this API. The unified path handles post-processing on explicit offscreen targets. It does not automatically capture a completed Simple frame. See [current architecture](docs/gpu_architecture.md).
