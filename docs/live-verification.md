# Live verification

A live Linux desktop probe ran on 2026-12-19 using Wayland and SDL's OpenGL renderer. The probe read back the expected red pixels at 320×240, after resizing to 480×360, and in fullscreen. The fullscreen window reported 1920×1080 and the readback viewport was 1440×1080. VSync was enabled successfully.

SDL3_ttf rendered a UTF-8 string into a 141×25 surface. A PulseAudio stream through PipeWire completed playback. A separate 0.35-second audio probe completed in approximately 0.36 seconds.

The interactive diagnostic received keyboard and UTF-8 text events. It also received a resize event, which can be generated during window creation. Mouse motion, scrolling and user-initiated resizing were not confirmed during that run. No gamepads were detected. Visual quality and audible quality still need the user's observation.

## Reproduce

Run on a desktop with the desired SDL drivers available.

```sh
nim c -d:release --path:src -r tools/live_check.nim
nim c -d:release --path:src -r tools/live_probe.nim
```

The interactive check closes after three minutes or on Escape. Press C to confirm visual quality, V for VSync, F11 for fullscreen, Space for a tone, and type to test text input. Move, click, scroll and resize to exercise the remaining prompts.

The automated live probe briefly enters fullscreen and plays a short tone. It restores the window afterward. Run it when that behavior is appropriate for the desktop session.

## Focused input check

Run `nim c -d:release --path:src -r tools/input_check.nim` on the desktop. Press and release A, S, D and Space three times each. Click left, middle and right three times each. Hold A and D together, then scroll. Finish with F10 or Escape.

The window displays held state and completed physical press/release cycles. It checks Fig's pressed, held and released states against each received event. The final console summary reports completion, repeats, focus losses and state mismatches. The diagnostic stays open for up to 15 minutes.

The first interactive attempt received no test cycles before timeout. Separately, the automated SDL event-path tests passed 100 keyboard cycles and 100 three-button mouse cycles, including repeat, chord and focus-loss behavior. Those tests use injected events and cannot verify physical devices.

## Completed physical input run

The user completed the second Wayland input diagnostic and confirmed it worked well. The recorded run passed with zero state mismatches and zero focus losses.

| Control | Completed cycles |
|---|---:|
| A | 17 |
| S | 12 |
| D | 17 |
| Space | 3 |
| Left mouse | 10 |
| Middle mouse | 3 |
| Right mouse | 7 |

The A+D chord and wheel were detected. The run also observed 62 key repeats, excluded from cycle counts. Visual quality and audible playback were confirmed by the user in the earlier live run.
