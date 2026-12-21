# Windows compatibility verification

## Fig 0.4.1 final rerun

| Check | Result |
| --- | --- |
| Windows 11 VM full suite, software Vulkan, Windows video and WASAPI | PASS, 88 checks |
| Linux full suite, GPU enabled | PASS, 87 checks |
| Clean local 0.4.1 installation | PASS | Fresh Windows source directory and isolated Nimble home installed 0.4.1; a separate consumer compiled and ran. Linux isolated installation also succeeded. |
| Strict Windows handle regression, stock SDL 3.4.22 | FAIL, 50 additional handles over 50 cycles |
| Strict Windows handle regression, isolated corrected SDL | PASS, zero growth |
| Physical GPU performance | UNVERIFIED |
| Physical audio output | UNVERIFIED |
| Alternate physical display resolutions | UNVERIFIED |

The handle failure originates in SDL cleanup. The isolated SDL correction is described in [the diagnosis](SDL_WINDOWS_HANDLES.md) and is not bundled with Fig. The default suite excludes the opt-in strict handle test. The display scaling checks below used the virtual display.

## Scope and environment

Tested the working checkout based on `ccd8064` on Windows 11 x64 in the existing QEMU/KVM VM. The guest used Nim 2.4.4, GCC and SDL3/SDL3_ttf from MSYS2 UCRT64. Windows reported Microsoft Basic Display Adapter and an emulated High Definition Audio Device.

GPU tests used Mesa 26.3.2 lavapipe through the Vulkan loader. This is CPU software rendering. No physical GPU was exposed to the guest.

## Results

| Area | Result | Evidence |
| --- | --- | --- |
| Native build and installation | PASS | Clean isolated `nimble install -y` from this checkout, `nimble list -i`, and a separately compiled and launched consumer. A separate clean `nimble install fig -y` fetched the existing registry package successfully. The registry package does not contain these local changes. |
| Audio | PASS, virtual | WASAPI opened the emulated HDA output. Font/media tests passed, including voice control, WAV completion and cleanup. Three two-second 440 Hz tones completed. QEMU's PCM capture contained a strong 440 Hz signal in 66 100 ms windows. |
| Audio without a device | FAIL as expected | Before adding the virtual HDA device, default playback failed. Dummy audio passed. This was a missing output device. |
| GPU rendering | PASS, software | SDL created graphics pipelines from SPIR-V. Readback checks passed for gradients, effects, scissor, texture upload, compute-to-render and window presentation. |
| GPU compute | PASS after fix | Vector operations, matrix multiplication, reduction, particles, cellular automata, partial workgroups, lifetime and readback tests passed on software Vulkan. Before the fix, the persistent-storage test intermittently returned zeros or crashed. |
| Display scaling | PASS, virtual | Windows window DPI was measured as 96, 120, 144 and 192, corresponding to 100%, 125%, 150% and 200%. At each scale the logical presentation tests passed for transformed synthetic pointer events, clipping, textures and text, along with resize/fullscreen transitions. |
| Window transitions | PASS | Native resize, fullscreen entry and exit, restored size, and fixed logical canvas were checked. |
| OS display-mode changes | UNVERIFIED | The virtual adapter enumerated only its current 1280×800, 32-bit mode. No alternate mode was available for a real switch. Restore returned success. |
| Regression suite | PASS | Windows `FIG_TEST_GPU=1` with Windows video, WASAPI and software Vulkan exited 0 with 88 passing checks. Linux Nim 2.4.2 full suite with GPU enabled exited 0 with 87 passing checks. The updated GPU regression was also rerun on both platforms. |
| Examples | PASS | All 31 runnable examples compiled and exited successfully on Windows. Interactive examples used smoke limits or a window-close request. Shader examples were run from the repository root so their relative asset paths resolve. |
| Repeated startup | PASS with limitation | 20 separate native application launches exited 0. A 50-cycle in-process window, texture and voice test completed, but Windows handle counts rose from 277 to 328. See the raw SDL comparison below. |
| Physical hardware | UNVERIFIED | Physical GPU acceleration, vendor drivers, physical display mode changes and audible playback were not tested. macOS was not run in this environment. |

## Changes and diagnosis

Windows Vulkan compute failed under repeated submissions. Waiting only before readback did not reliably fix it. Waiting for prior submissions before recording a new compute dispatch, and before a download, passed the stress test and the new snapshot regression. Multiple passes in a single batch can still be recorded together. This is a conservative Windows Vulkan workaround. It can reduce throughput and can make `readAsync` wait for earlier work. The exact division of responsibility between SDL, the software driver and synchronization in Fig remains unproven.

The new window test checks resize/fullscreen state and logical dimensions. The Windows lifecycle test repeats initialization, window/texture creation and audio voices and prints process metrics. A raw SDL-only diagnostic reproduced a handle increase without Fig. In 100 cycles, raw SDL gamepad initialization grew from 220 to 319 handles, and Fig headless initialization showed the same change. Raw SDL events-only and zero-flag cycles remained at 143 handles. A raw video probe also grew by 99 handles. This points to SDL or its Windows dependencies. A subsequent standalone SDL source build isolated the missing CloseHandle in SDL 3.4.22. An isolated corrected SDL build eliminated the growth. See [the detailed diagnosis](SDL_WINDOWS_HANDLES.md). Separate process exits release their OS resources.

The compute example now registers cleanup immediately after each allocation so a failed shader load does not obscure the original error with a device-close error.

## Reproduce

From the repository root with SDL3 and SDL3_ttf available:

```text
nimble install -y
nimble list -i
bash scripts/test.sh
```

For GPU tests, set `FIG_TEST_GPU=1` and select an available Vulkan driver. On PowerShell, for example:

```powershell
$env:FIG_TEST_GPU = '1'
bash scripts/test.sh
nim c -r --path:src tests/gpu_phase3.nim
nim c -r --path:src tests/window_transitions.nim
nim c -r --path:src tools/windows_sdl_handle_probe.nim gamepad
nim c -r --path:src tools/windows_display_modes.nim
```

The test script defaults to dummy video and audio. For native Windows display and audio testing, set `SDL_VIDEODRIVER=windows` and `SDL_AUDIODRIVER=wasapi` before running it. The GPU tests need a working Vulkan implementation and the repository's `phase3/shaders` assets. The display-mode diagnostic temporarily changes the guest display mode if an alternate is available and restores it afterward. Run it in a disposable test environment.

The handle probe modes are `none`, `events`, `gamepad`, `video` and `fig`. Its metrics are observations, not a leak-free assertion. The strict handle regression and source-level diagnosis are documented in [SDL_WINDOWS_HANDLES.md](SDL_WINDOWS_HANDLES.md). Physical GPU performance, physical audio output and alternate physical display resolutions remain unverified.

This historical verification preceded the local 0.4.1 preparation. No push or publication was performed.
