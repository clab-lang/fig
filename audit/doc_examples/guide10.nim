## handle invalid surface dimensions

import fig
initialize(headless = true)
try:
  let s = newSurface(0, 10)
  s.close()
except FigError as error:
  echo "Could not create surface: ", error.msg
finally:
  shutdown()
