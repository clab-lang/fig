## move the view independently of the world

import fig

var camera = initCamera()
game(640, 480, "Camera"):
  camera.position += movement(Arrows) * 150 * dt
  if held(keyQ): camera.zoom = max(0.25'f32, camera.zoom - dt.float32)
  if held(keyE): camera.zoom = min(4'f32, camera.zoom + dt.float32)
  background Black
  withCamera(camera):
    rectangle(200, 150, 100, 80, Blue)
  screenSpace:
    text("Arrows pan, Q/E zoom", 12, 12)
