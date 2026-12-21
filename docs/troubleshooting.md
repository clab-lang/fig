# Troubleshooting

## SDL headers or libraries missing

Install SDL3 and SDL3_ttf development files for the same architecture as your compiler. Check the compiler include and linker search paths. SDL2 is a different API and cannot substitute for SDL3.

## No available video device

For a desktop application, run inside a graphical session with a working SDL video driver. For automated smoke tests, set SDL_VIDEODRIVER=dummy. For CPU-only applications, use initialize(headless=true).

## Audio device unavailable

Check the operating system audio device and SDL driver. SDL_AUDIODRIVER=dummy supports automated tests without audible output.

## Shutdown rejects live resources

Close textures, windows, surfaces, fonts, voices and gamepads before shutdown. A window refuses to close while its textures are open. Close mixers and music players first.

## Text is missing

Load a font containing the needed glyphs. Text input requires startTextInput on the relevant window. The bundled example font covers many common scripts but does not guarantee all Unicode glyphs.

## VSync fails

Renderer support varies. Leave VSync disabled and use a FrameClock limiter if the renderer does not support it.

## GPU creation fails

Check `pkg-config --modversion sdl3`. The shared window requires SDL 3.4 or newer. On Apple Silicon, check Metal availability and the MSL sidecars. On Linux, check Vulkan availability and start from the checkout when using sample shader paths. Linux headless GPU tests need `SDL_VIDEODRIVER=offscreen`. The dummy video driver cannot create this device. Fig reports failures without selecting a CPU implementation.

## The texture belongs to another device

Create the target with the current game's `gpuDevice`. Submit its commands before drawing. Close the target before the window and create a new target for a different game. Avoid waiting for the entire device each frame.
