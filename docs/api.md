# Public API guide

Import fig for the public API. All resource creation requires initialize first. Failures generally raise FigError.

## Lifecycle and display

- initialize(headless = false), shutdown(), backendVersion()
- setMode(width, height, title, resizable = true, hidden = false, fullscreen = false) returns Window
- Window.close, setTitle, resize, setFullscreen, setVisible, setVsync, setLogicalSize, size, pixelSize, id
- Window.fill, flip, setClip, clearClip, capture, rendererName
- videoDriver()
- newSurface(width, height) returns Surface
- Surface.close, size, fill, pixel, setPixel, blit, setClip, clearClip, setAlpha, setColor
- window.newTexture(surface) returns Texture
- Texture.close, blit, setAlpha, setColor

## Values and drawing

- rgb(r, g, b, a = 255), Black, White, Red, Green, Blue, Transparent
- rect(x, y, w, h), vec2(x, y), Point, Vec2
- Vector addition, subtraction, scalar multiplication and division, dot, length, distance, normalized, rotated, lerp
- contains, overlaps, intersection, circlesOverlap
- draw.line, polyline, rectangle, roundedRectangle, circle, ellipse, polygon
- rectangles(window, color, rects) submits filled rectangles in batches

## Input

- Event, EventKind, Input, Key, beginFrame, update, held, pressed, released
- pollEvent, waitEvent, newEventType, post
- startTextInput, stopTextInput, gamepads, openGamepad, Gamepad.close
- Input.mouse, mouseHeld, mousePressed, mouseReleased
- Event.key, axis, button; Gamepad.padAxis and padButton, quitRequested

## Images

- loadImage, saveImage with png, jpeg or bmp
- crop, scaled, flipped, rotated, withPixels
- PixelView supports indexed reads and writes inside the withPixels block

## Timing

- seconds, initClock, FrameClock.tick and fps
- initFixedStep, FixedStep.advance, alpha and dropped
- Timers.schedule, cancel and advance

## Sprites

- newSprite, Sprite.update, bounds, collides, circleCollides
- Group.add, remove, len, sprites, update and render
- newMask, maskFromSurface, maskOverlap
- initSpatialIndex, rebuild and query

## Audio and text

- loadSound reads WAV, tone generates a short sound
- Sound.play returns Voice with pause, resume, stop, setVolume, finished and close
- initMixer, Mixer.play, update and close
- MusicPlayer.playMusic, pause, resume, setVolume and stop
- loadFont, Font.measure, renderText, window.drawText with left, center or right alignment

## Fig Simple

The original Core API above remains available. The new managed `game` block adds target-free drawing, contextual input, cached assets, text, camera scopes and debugging. See [the Simple guide](simple.md) and [the cheatsheet](../CHEATSHEET.md). Use `simulate` for unpaced fixed-step work, or `initSimulation` for a controllable simulation clock. The Core `loadFontData` copies font bytes into an owned stream, and `Texture.size()` returns pixel dimensions.

## Optional modules

- [UI](ui.md) provides immediate-mode widgets, layouts and graphs.
- [GPU](gpu.md) provides devices, typed buffers, compute pipelines, batches, fences and readback.
- [Shaders](shaders.md) provides render targets, samplers, graphics pipelines, effects and GPU windows.
- [Shader toolchain](shader_toolchain.md) documents SPIR-V compilation and binding layouts.
