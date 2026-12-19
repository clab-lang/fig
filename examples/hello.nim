import fig
initialize()
let screen = setMode(800,600,"Hello, Fig!")
try:
  screen.fill(Black)
  screen.flip()
  discard
finally:
  screen.close()
  shutdown()
