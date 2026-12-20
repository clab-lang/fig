## check audit resources

import std/[unittest, os]
import fig

suite "audit resources":
  test "repeated initialization and shutdown":
    for i in 0..<100:
      initialize(headless=true)
      shutdown()
  test "closed resources reject access and close is idempotent":
    initialize()
    let w = setMode(64,64,"closed",hidden=true)
    let s = newSurface(4,4)
    let t = w.newTexture(s)
    t.close()
    t.close()
    expect FigError: t.blit(0,0,4,4)
    s.close()
    s.close()
    expect FigError: discard s.pixel(0,0)
    w.close()
    w.close()
    expect FigError: w.fill(Black)
    shutdown()
  test "large textures and owner mismatch":
    initialize()
    let a = setMode(64,64,"owner A",hidden=true)
    let b = setMode(64,64,"owner B",hidden=true)
    let s = newSurface(4096,4096)
    s.fill(Green)
    let t = a.newTexture(s)
    var group: Group
    group.add(newSprite(vec2(0,0),vec2(4,4),texture=t))
    expect FigError: group.render(b)
    group.render(a)
    a.flip()
    expect FigError: a.close()
    t.close()
    s.close()
    a.close()
    b.close()
    shutdown()
  test "malformed image and missing assets":
    initialize(headless=true)
    let path = ".build/malformed-image.bin"
    writeFile(path,"\x89PNG\r\n\x1a\ninvalid image data")
    defer: removeFile(path)
    expect FigError: discard loadImage(path)
    expect FigError: discard loadImage(".build/nonexistent.png")
    expect FigError: discard loadSound(".build/nonexistent.wav")
    expect FigError: discard loadFont(".build/nonexistent.ttf",12)
    shutdown()
  test "cleanup through an exception":
    initialize()
    try:
      let w = setMode(32,32,"exception",hidden=true)
      let s = newSurface(4,4)
      let t = w.newTexture(s)
      try:
        raise newException(FigError,"intentional")
      finally:
        t.close()
        s.close()
        w.close()
    except FigError: discard
    shutdown()
  test "group membership after removing dead sprites":
    var group: Group
    let a = newSprite(vec2(0,0),vec2(4,4))
    let b = newSprite(vec2(8,0),vec2(4,4))
    group.add(a)
    group.add(b)
    group.update(1)
    group.add(a)
    check group.len == 2
    b.alive = false
    group.update(1)
    check group.len == 1
    b.alive = true
    group.add(b)
    check group.len == 2
    group.remove(a)
    group.add(a)
    check group.len == 2
