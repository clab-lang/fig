## upload surface pixels to a texture

import fig
initialize()
let w = setMode(320, 240, "Surface demo")
let s = newSurface(32, 32)
s.fill(Blue)
s.setPixel(0, 0, Red)
let t = w.newTexture(s)
w.fill(Black)
t.blit(40, 40, 96, 96)
let shot = w.capture()
echo shot.size()
w.flip()
shot.close()
t.close()
s.close()
w.close()
shutdown()
