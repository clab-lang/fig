# Tutorials

## Your first window

Initialize Fig, create a window, and keep polling events until a close request arrives. Clear and present each frame. The quickstart in README.md is a complete application. Run examples/hello.nim to see the smallest loop.

## Move a shape

Keep a position as a Vec2. At the start of each frame, call tick on a FrameClock. Its return value is elapsed seconds. Multiply a velocity by this value to move at a consistent rate. Read held keys after draining events. examples/keyboard.nim demonstrates movement and window bounds.

## Work with images

Create a CPU surface with newSurface or load one with loadImage. Draw into it, then create a texture with window.newTexture(surface). Blit the texture each frame and close it before closing the window. examples/transforms.nim shows rotation.

## Simulate at a fixed rate

Initialize a FixedStep with initFixedStep(60). Call advance(dt) each frame and run that many updates using fixed.step. Render once after updating. examples/bouncing_balls.nim and examples/sprite_game.nim demonstrate this pattern.

## Scale up

Store moving objects in a sequence and reuse drawing buffers. Submit filled rectangles through rectangles for batching. examples/stress.nim accepts --objects:100000 and implements application-owned camera movement.
