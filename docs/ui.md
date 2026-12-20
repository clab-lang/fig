# Fig UI

Import `fig/ui` alongside `fig`. For explicit control, create a context once and call `uiFrame` inside the game. The context belongs to one window and closes when the game exits. Use the main thread.

```nim
import fig
import fig/ui

var controls = initUi()
var speed = 1.0
game(800, 600, "Controls"):
  background Black
  uiFrame(controls, window, input):
    panel("Simulation", rect(10, 10, 250, 180)):
      discard slider("Speed", speed, 0, 10)
      if button("Reset"): speed = 1
```

Values live in your application. Widgets returning `bool` report changes or activation. Widgets use screen coordinates even inside a Simple camera scope. Do not nest UI frames or put them inside a Simple clipping scope. UI clears the renderer clip at frame end.

## Widgets

- `label(name)`, `button(name)`, `checkbox(name, varBool)`, `radioButton(name, selectedBool)`
- `slider(name, varFloat, low, high)`, `numericInput(name, varFloat, low, high)`
- `textField(name, varString)`, `dropdown(name, varInt, choices)`, `colorPicker(name, varColor)`
- `progressBar(name, fraction)`, `separator()`, `tooltip(message)` after an interactive widget
- `plot(name, floatArray)`, `barGraph(name, floatArray)`, `histogram(name, floatArray, bins=16)`, `performanceGraph(name, floatArray)`, `statistic(name, value)`

```nim
import fig
import fig/ui

var controls = initUi(lightTheme())
var name = "World"
var enabled = true
var mode = 0
let samples = [1.0, 3.0, 2.0, 4.0]
game(640, 480, "Widgets"):
  background Black
  uiFrame(controls, window, input):
    scrollPanel("Settings", rect(10, 10, 250, 420)):
      discard textField("Name", name)
      discard checkbox("Enabled", enabled)
      discard dropdown("Mode", mode, ["One", "Two"])
      progressBar("Energy", 0.7)
      plot("Samples", samples)
```

Layouts advance vertically by default. Use `row(height):` or `column(height):` for nested layouts, `nextSize(w,h)` for the next widget, or `at(rect)` for explicit screen coordinates. `panel`, `scrollPanel`, `collapsible(name, varBool):` and `idScope(name):` support grouping. IDs incorporate the enclosing layout and occurrence. Use stable names and scopes when reordering controls.

```nim
import fig
import fig/ui

var controls = initUi()
game(640, 480, "Layout"):
  background Black
  uiFrame(controls, window, input):
    panel("Actions", rect(10, 10, 300, 160)):
      row(40):
        nextSize(90, 28)
        discard button("Start")
        nextSize(90, 28)
        discard button("Stop")
```

## Input and style

Click to focus, use Tab or Shift+Tab to move focus, and Enter or Space to activate buttons. Sliders respond to arrow keys. Text editing supports arrows, Home, End, selection with Shift, Ctrl+A/C/X/V, Backspace and Delete. Clipboard operations use SDL where available. The OS text-input service is enabled while a text field has focus. IME composition and platform-specific shortcuts need manual verification.

After drawing the UI, use `controls.mouseCaptured()` and `controls.keyboardCaptured()` to avoid handling the same input in your application. These reflect the most recently processed UI frame. Actions before the UI see the previous frame's capture state.

Use `darkTheme()` or `lightTheme()` with `initUi`. Change `controls.theme` fields for colors, radius, fontSize, spacing, padding and rowHeight. The UI owns its font and up to 256 cached text textures. A changed font size rebuilds the cache. Call `close(controls)` for early release while its window is open. Do not close the borrowed window.

## Errors and performance

Invalid slider ranges, invalid numeric ranges and unbalanced frames raise `ValueError`. SDL failures generally raise `FigError`. A context cannot move to another window until closed. Large widget counts incur draw calls and text formatting. Graphs scan input for bounds and draw at most one sample per horizontal pixel. Nonfinite values are ignored, and constant series are centered. Histograms use bounded bin counts.

See [UI benchmarks](../UI_BENCHMARKS.md) and the [showcase](../examples/phase3/ui_showcase.nim).

## Automatic frames

For a single set of controls, import both modules and call widgets directly in `game` or `gpuGame`. The first widget starts the frame. Fig releases the default context on exit. Keep your variables outside the loop. Check [lesson 7](lessons.md#7-build-a-control) for a runnable slider. Choose explicit frames when you need themes, mouse capture or keyboard capture. Avoid mixing default and explicit controls on the same input.
