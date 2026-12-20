## Optional 2D camera. Position is the world point at the top-left of the screen.
import std/math
import ./geometry

type Camera* = object
  position*: Vec2
  zoom*: float32

proc initCamera*(position = vec2(0, 0), zoom = 1'f32): Camera =
  if not (zoom > 0) or classify(zoom) in {fcNan, fcInf, fcNegInf}:
    raise newException(ValueError, "Camera zoom must be finite and positive")
  Camera(position: position, zoom: zoom)

proc reset*(camera: var Camera) =
  camera = initCamera()

proc valid(camera: Camera) =
  if not (camera.zoom > 0) or classify(camera.zoom) in {fcNan, fcInf, fcNegInf}:
    raise newException(ValueError, "Camera zoom must be finite and positive; use initCamera")

proc worldToScreen*(camera: Camera, point: Vec2): Vec2 =
  camera.valid()
  (point-camera.position)*camera.zoom

proc screenToWorld*(camera: Camera, point: Vec2): Vec2 =
  camera.valid()
  point/camera.zoom+camera.position
