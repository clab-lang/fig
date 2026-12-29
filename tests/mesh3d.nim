## math and mesh data tests. no GPU needed.
import std/[unittest, math]
import fig/math3d

suite "3D math":
  test "the camera target projects to the middle":
    let c = initCamera3D(vec3(3, 4, 5), vec3(1, 0, -1))
    let p = c.project(c.target, 800, 600)
    check p.visible
    check abs(p.x - 400) < 0.01 and abs(p.y - 300) < 0.01
  test "a picking ray passes back through the projected point":
    let c = initCamera3D()
    let point = vec3(1.5, 0.5, -2)
    let p = c.project(point, 800, 600)
    let (origin, direction) = c.ray(p.x, p.y, 800, 600)
    let along = (point - origin).dot(direction)
    check (origin + direction * along - point).length < 0.001
  test "points behind the camera are not visible":
    let c = initCamera3D(vec3(0, 0, 5))
    check not c.project(vec3(0, 0, 10), 800, 600).visible
  test "depth runs from zero at near to one at far":
    let c = initCamera3D(vec3(0, 0, 0), vec3(0, 0, -1), near = 1, far = 100)
    let m = c.projection(1) * c.view
    for (z, expected) in [(-1'f32, 0'f32), (-100'f32, 1'f32)]:
      let clip = m[10]*z + m[14]
      let w = m[11]*z + m[15]
      check abs(clip / w - expected) < 0.001
  test "transform scales before turning and moving":
    let m = transform(vec3(10, 0, 0), vec3(2, 1, 1), PI.float32 / 2)
    # the local x axis ends up pointing along -z
    check abs(m[0]) < 0.001 and abs(m[2] + 2) < 0.001
    check m[12] == 10
  test "vector components may mix number types":
    check vec3(0, -0.5, 2'f32) == Vec3(x: 0, y: -0.5, z: 2)
