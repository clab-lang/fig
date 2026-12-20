## move sprites in a group

import fig
initialize(headless = true)
var group: Group
let a = newSprite(vec2(0, 0), vec2(10, 10), Green)
let b = newSprite(vec2(8, 0), vec2(10, 10), Red)
a.velocity = vec2(2, 0)
group.add(a)
group.add(b)
group.update(0.5)
echo a.collides(b)
var grid = initSpatialIndex(16)
grid.rebuild(group)
echo grid.query(rect(0, 0, 20, 20)).len
var mask = newMask(2, 2)
mask[0, 0] = true
echo maskOverlap(mask, mask, 0, 0)
shutdown()
