import std/unittest
import fig/[gpu, shaders, mesh3d]

proc pixel(data: seq[uint8], x, y: int): array[3, int] =
  let i = (y*64 + x) * 4
  [data[i].int, data[i+1].int, data[i+2].int]

suite "3D rendering":
  setup:
    let device = initGpu()
    let renderer = device.renderer3D()
    let target = device.renderTarget(64, 64)
    let cube = device.mesh(cubeVertices())
    let ball = device.mesh(sphereVertices())
    renderer.ambient = 1          # flat colors make pixels predictable
    let camera = initCamera3D(vec3(0, 0, 5))
    let red = Item3D(mesh: cube, model: transform(vec3(0, 0, 1), vec3(1, 1, 1)),
                     color: [1'f32, 0, 0, 1])
    let green = Item3D(mesh: cube, model: transform(vec3(0, 0, -1), vec3(3, 3, 1)),
                       color: [0'f32, 1, 0, 1])
  teardown:
    cube.close()
    ball.close()
    target.close()
    renderer.close()
    device.close()

  test "nearer surfaces hide farther ones in either draw order":
    for items in [@[red, green], @[green, red]]:
      renderer.render(target, camera, items, [0'f32, 0, 1, 1])
      let data = target.readPixels()
      check data.pixel(32, 32) == [255, 0, 0]    # front cube
      check data.pixel(16, 32) == [0, 255, 0]    # back cube around it
      check data.pixel(1, 1) == [0, 0, 255]      # background
  test "lighting darkens faces turned away from the light":
    renderer.ambient = 0.2
    renderer.lightDirection = vec3(0, 0, -1)
    renderer.render(target, camera, [red])
    check target.readPixels().pixel(32, 32)[0] in 49..53
    renderer.lightDirection = vec3(0, 0, 1)
    renderer.render(target, camera, [red])
    check target.readPixels().pixel(32, 32)[0] == 255
  test "spheres are visible from outside":
    renderer.render(target, camera,
      [Item3D(mesh: ball, model: transform(vec3(0, 0, 0), vec3(2, 2, 2)), color: [1'f32, 1, 1, 1])])
    let data = target.readPixels()
    check data.pixel(32, 32) == [255, 255, 255]
    check data.pixel(2, 2) == [0, 0, 0]
  test "OBJ faces triangulate and wrong input is rejected":
    let quad = parseObj("v -1 -1 0\nv 1 -1 0\nv 1 1 0\nv -1 1 0\nf 1 2 3 4\n")
    check quad.len == 6
    check quad[0].normal == vec3(0, 0, 1)
    check parseObj("v 0 0 0\nv 1 0 0\nv 0 1 0\nf -3 -2 -1\n").len == 3
    expect ValueError: discard parseObj("v 0 0 0\nf 1 2 3\n")
    let m = device.mesh(quad)
    renderer.render(target, camera, [Item3D(mesh: m, model: identity(), color: [1'f32, 0, 0, 1])])
    check target.readPixels().pixel(32, 32) == [255, 0, 0]
    m.close()
