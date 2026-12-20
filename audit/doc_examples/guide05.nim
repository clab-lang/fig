## edit and mirror pixels

import fig
initialize(headless = true)
let s = newSurface(8, 6)
s.fill(Black)
withPixels(s, p):
  p[1, 2] = Green
let cropImage = s.crop(rect(0, 0, 4, 4))
let mirror = cropImage.flipped(horizontal = true)
let large = mirror.scaled(16, 16)
let turn = large.rotated(90)
echo turn.size()
turn.close()
large.close()
mirror.close()
cropImage.close()
s.close()
shutdown()
