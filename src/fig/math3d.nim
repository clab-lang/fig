## 3D vectors, matrices and a perspective camera. no SDL dependency.
## right handed, y up, and clip depth runs from 0 to 1 as SDL GPU expects.
import std/math

type
  Vec3* = object
    x*, y*, z*: float32
  Mat4* = array[16, float32]   ## column major
  Camera3D* = object
    position*, target*: Vec3
    fov*: float32              ## vertical field of view in degrees
    near*, far*: float32

func vec3*[A, B, C: SomeNumber](x: A, y: B, z: C): Vec3 = Vec3(x: x.float32, y: y.float32, z: z.float32)
func `+`*(a, b: Vec3): Vec3 = vec3(a.x+b.x, a.y+b.y, a.z+b.z)
func `-`*(a, b: Vec3): Vec3 = vec3(a.x-b.x, a.y-b.y, a.z-b.z)
func `*`*(a: Vec3, k: SomeNumber): Vec3 = vec3(a.x*k.float32, a.y*k.float32, a.z*k.float32)
func dot*(a, b: Vec3): float32 = a.x*b.x + a.y*b.y + a.z*b.z
func cross*(a, b: Vec3): Vec3 =
  vec3(a.y*b.z - a.z*b.y, a.z*b.x - a.x*b.z, a.x*b.y - a.y*b.x)
func length*(a: Vec3): float32 = sqrt(a.dot(a))
func normalized*(a: Vec3): Vec3 =
  let n = a.length
  if n == 0: a else: a * (1'f32 / n)

func identity*(): Mat4 =
  result[0] = 1; result[5] = 1; result[10] = 1; result[15] = 1

func `*`*(a, b: Mat4): Mat4 =
  for column in 0..3:
    for row in 0..3:
      for k in 0..3:
        result[column*4+row] += a[k*4+row] * b[column*4+k]

func translation*(v: Vec3): Mat4 =
  result = identity()
  result[12] = v.x; result[13] = v.y; result[14] = v.z

func scaling*(v: Vec3): Mat4 =
  result[0] = v.x; result[5] = v.y; result[10] = v.z; result[15] = 1

func rotationY*(radians: float32): Mat4 =
  result = identity()
  result[0] = cos(radians); result[2] = -sin(radians)
  result[8] = sin(radians); result[10] = cos(radians)

func transform*(position, size: Vec3, yaw = 0'f32): Mat4 =
  ## scale, then turn about the y axis, then move
  translation(position) * rotationY(yaw) * scaling(size)

func initCamera3D*(position = vec3(6, 6, 10), target = vec3(0, 0, 0),
                   fov = 55'f32, near = 0.1'f32, far = 500'f32): Camera3D =
  Camera3D(position: position, target: target, fov: fov, near: near, far: far)

func basis(c: Camera3D): tuple[right, up, forward: Vec3] =
  let forward = (c.target - c.position).normalized
  var right = forward.cross(vec3(0, 1, 0))
  if right.length < 1e-5'f32: right = vec3(1, 0, 0)   # looking straight up or down
  right = right.normalized
  (right, right.cross(forward), forward)

func view*(c: Camera3D): Mat4 =
  let (r, u, f) = c.basis
  result = [r.x, u.x, -f.x, 0'f32,
            r.y, u.y, -f.y, 0'f32,
            r.z, u.z, -f.z, 0'f32,
            -r.dot(c.position), -u.dot(c.position), f.dot(c.position), 1'f32]

func projection*(c: Camera3D, aspect: float32): Mat4 =
  let t = 1'f32 / tan(degToRad(c.fov) / 2)
  result[0] = t / aspect
  result[5] = t
  result[10] = c.far / (c.near - c.far)
  result[11] = -1
  result[14] = c.near * c.far / (c.near - c.far)

func project*(c: Camera3D, point: Vec3, width, height: float32):
    tuple[x, y: float32, visible: bool] =
  ## pixel position of a world point in a viewport of this size
  let (r, u, f) = c.basis
  let d = point - c.position
  let depth = d.dot(f)
  if depth < c.near: return (0'f32, 0'f32, false)
  let scale = height / 2 / tan(degToRad(c.fov) / 2) / depth
  (width/2 + d.dot(r)*scale, height/2 - d.dot(u)*scale, true)

func ray*(c: Camera3D, x, y, width, height: float32): tuple[origin, direction: Vec3] =
  ## the world ray under a viewport pixel, for picking
  let (r, u, f) = c.basis
  let t = tan(degToRad(c.fov) / 2)
  let sx = (x - width/2) / (height/2) * t
  let sy = (height/2 - y) / (height/2) * t
  (c.position, (f + r*sx + u*sy).normalized)
