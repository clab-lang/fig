## draw shapes in memory

import fig
initialize(headless = true)
let s = newSurface(160, 120)
s.fill(Black)
draw.circle(s, Green, vec2(40, 40), 22, true)
draw.rectangle(s, Blue, rect(75, 15, 60, 35))
draw.line(s, White, vec2(10, 90), vec2(140, 70), 3)
draw.polygon(s, Red, [vec2(80, 100),
  vec2(100, 65), vec2(120, 100)])
echo distance(vec2(0, 0), vec2(3, 4))
s.close()
shutdown()
