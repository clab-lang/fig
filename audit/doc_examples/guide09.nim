## measure and render unicode text

import fig
initialize(headless = true)
let font = loadFont(
  "examples/assets/NotoSans-Regular.ttf", 24)
let message = "Hello, κόσμε"
let dimensions = font.measure(message)
echo dimensions
let textImage = font.renderText(message, White)
echo textImage.size()
textImage.close()
font.close()
shutdown()
