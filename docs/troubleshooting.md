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
