## optional immediate-mode UI. use uiFrame inside a fig game.
import std/[tables, hashes, math, unicode, strutils, os]
import ../fig

const uiFontData = staticRead(currentSourcePath().parentDir / "assets" / "NotoSans-Regular.ttf")

type
  Theme* = object
    background*, panel*, accent*, text*, border*, hover*, active* , muted*: Color
    radius*, fontSize*, spacing*, padding*, rowHeight*: int
  Layout = object
    area, clip: Rect
    x, y, scroll: int
    horizontal: bool
    id: Hash
  Ui* = ref object
    theme*: Theme
    window: Window
    input: ptr Input
    filtered: Input
    font: Font
    texts: Table[(string,uint32), Texture]
    layouts: seq[Layout]
    counts: Table[Hash, int]
    scrolls: Table[Hash, int]
    order, previous: seq[Hash]
    lastId: Hash
    lastRect: Rect
    hot, active, focus, opened, editing: Hash
    cursor: int
    numberBuffer: string
    numberId: Hash
    loadedFontSize: int
    selection: int
    textStarted, inFrame: bool
    nextRect: Rect
    hasRect: bool
    nextW, nextH: int
    mouseUsed, keyboardUsed: bool

proc darkTheme*(): Theme =
  ## get dark panel colors and default sizing
  Theme(background: rgb(22,25,32), panel: rgb(34,39,49),
    accent: rgb(77,158,255), text: rgb(235,240,248), border: rgb(65,73,88),
    hover: rgb(54,65,83), active: rgb(40,95,160), muted: rgb(145,157,175),
    radius: 6, fontSize: 16, spacing: 6, padding: 10, rowHeight: 28)
proc lightTheme*(): Theme =
  ## get light panel colors and default sizing
  Theme(background: rgb(235,239,245), panel: rgb(250,251,253),
    accent: rgb(30,105,200), text: rgb(24,32,44), border: rgb(190,200,215),
    hover: rgb(222,231,245), active: rgb(184,210,246), muted: rgb(92,104,120),
    radius: 6, fontSize: 16, spacing: 6, padding: 10, rowHeight: 28)
proc initUi*(theme = darkTheme()): Ui =
  ## create a context that keeps focus between frames
  Ui(theme: theme)

proc captureMouse(value: bool): bool
  {.importc: "SDL_CaptureMouse", header: "<SDL3/SDL.h>".}
proc clipboardGet(): cstring {.importc: "SDL_GetClipboardText", header: "<SDL3/SDL.h>".}
proc clipboardSet(s: cstring): bool {.importc: "SDL_SetClipboardText", header: "<SDL3/SDL.h>".}
proc sdlFree(p: pointer) {.importc: "SDL_free", header: "<SDL3/SDL.h>".}

proc close*(ui: Ui) =
  ## stop text entry and mouse capture before releasing the font and cached labels
  if ui == nil: return
  if ui.textStarted and ui.window != nil:
    ui.window.stopTextInput()
  ui.textStarted = false
  if ui.active != 0: discard captureMouse(false)
  for t in ui.texts.values: t.close()
  ui.texts.clear()
  if ui.font != nil: ui.font.close()
  ui.font = nil
  ui.window = nil
  ui.input = nil
  ui.active = 0
  ui.focus = 0
  ui.opened = 0
  ui.editing = 0
  ui.inFrame = false
  ui.hot = 0
  ui.mouseUsed = false
  ui.keyboardUsed = false

proc mouseCaptured*(ui: Ui): bool =
  ## check whether controls are using the pointer
  ui.mouseUsed or ui.active != 0 or ui.opened != 0
proc keyboardCaptured*(ui: Ui): bool =
  ## check whether controls are using the keyboard
  ui.keyboardUsed or ui.focus != 0
proc hovered*(ui: Ui): bool =
  ## check whether a widget is under the pointer
  ui.hot != 0

proc requireFrame(ui: Ui) =
  if ui == nil or not ui.inFrame: raise newException(ValueError, "Use widgets inside uiFrame")

proc beginUi(ui: Ui, window: Window, input: var Input) =
  if ui == nil or ui.inFrame: raise newException(ValueError, "Invalid or nested UI frame")
  if ui.window != nil and ui.window != window:
    raise newException(ValueError, "A UI context belongs to one window until closed")
  if ui.font != nil and ui.loadedFontSize != ui.theme.fontSize:
    for t in ui.texts.values: t.close()
    ui.texts.clear()
    ui.font.close()
    ui.font = nil
  if ui.font == nil:
    ui.font = loadFontData(uiFontData, ui.theme.fontSize.float)
    ui.loadedFontSize = ui.theme.fontSize
  ui.window = window
  ui.filtered = input.forWindow(window.id())
  ui.input = addr ui.filtered
  ui.inFrame = true
  ui.hot = 0
  ui.mouseUsed = false
  ui.keyboardUsed = false
  ui.counts.clear()
  if ui.filtered.mousePressed(Left.ord): ui.focus = 0
  ui.order.setLen(0)
  ui.layouts.setLen(0)
  let sz = window.logicalSize()
  let bounds = rect(0, 0, sz.w, sz.h)
  ui.layouts.add Layout(area: bounds, clip: bounds, id: Hash(1))
  if ui.filtered.pressed(keyTab) and ui.previous.len > 0:
    var idx = ui.previous.find(ui.focus)
    if ui.filtered.held(keyLeftShift) or ui.filtered.held(keyRightShift):
      idx = if idx <= 0: ui.previous.high else: idx-1
    else:
      idx = (idx+1) mod ui.previous.len
    ui.focus = ui.previous[idx]
    ui.keyboardUsed = true
  if ui.filtered.pressed(keyEscape):
    ui.opened = 0
    ui.focus = 0

proc endUi(ui: Ui) =
  try:
    if ui.focus != 0 and ui.focus notin ui.order: ui.focus = 0
    if ui.active != 0 and ui.input[].mouseReleased(Left.ord):
      ui.active = 0
      discard captureMouse(false)
    let wantText = ui.focus != 0 and ui.focus == ui.editing
    if wantText and not ui.textStarted:
      ui.window.startTextInput()
      ui.textStarted = true
    elif not wantText and ui.textStarted:
      ui.window.stopTextInput()
      ui.textStarted = false
    ui.previous = ui.order
  finally:
    ui.window.clearClip()
    ui.input = nil
    ui.inFrame = false
    ui.layouts.setLen(0)

template uiFrame*(context: Ui, window: Window, input: var Input, body: untyped) =
  ## the context is closed automatically when the owning game exits.
  block:
    let uiOwner = context
    if uiOwner == nil: raise newException(ValueError, "UI context is nil")
    if uiOwner.window == nil:
      onGameClose(proc() = uiOwner.close())
    beginUi(uiOwner, window, input)
    let uiCtx {.inject.} = uiOwner
    try: body
    finally: endUi(uiOwner)

proc widgetId(ui: Ui, name: string): Hash =
  # combine the parent, label and occurrence so repeated labels stay distinct
  let base = !$((ui.layouts[^1].id !& hash(name)))
  let n = ui.counts.getOrDefault(base)
  ui.counts[base] = n+1
  result = !$(base !& hash(n))
  if result == 0: result = 1

proc allocate(ui: Ui, width = 0, height = 0): Rect =
  ui.requireFrame()
  if ui.hasRect:
    result = ui.nextRect
    ui.hasRect = false
    return
  let l = addr ui.layouts[^1]
  let w = if ui.nextW > 0: ui.nextW elif width > 0: width else: max(1, l.area.w.int - 2*ui.theme.padding)
  let h = if ui.nextH > 0: ui.nextH elif height > 0: height else: ui.theme.rowHeight
  result = rect(l.area.x.int+ui.theme.padding+l.x, l.area.y.int+ui.theme.padding+l.y-l.scroll, w, h)
  if l.horizontal: l.x += w+ui.theme.spacing
  else: l.y += h+ui.theme.spacing
  ui.nextW = 0
  ui.nextH = 0

template at*(area: Rect) =
  ## place the next widget in a specific rectangle
  uiCtx.nextRect = area
  uiCtx.hasRect = true
template nextSize*(w, h: int) =
  ## set dimensions for the next widget
  uiCtx.nextW = w
  uiCtx.nextH = h

proc box(ui: Ui, r: Rect, color: Color) =
  draw.roundedRectangle(ui.window, color, r, ui.theme.radius, filled=true)
  draw.roundedRectangle(ui.window, ui.theme.border, r, ui.theme.radius, filled=false)
proc caption(ui: Ui, message: string, r: Rect, color: Color) =
  if message.len == 0: return
  # pack the four channels once instead of formatting two strings per caption
  let rgba = color.r.uint32 shl 24 or color.g.uint32 shl 16 or
             color.b.uint32 shl 8 or color.a.uint32
  let key = (message, rgba)
  var tex = ui.texts.getOrDefault(key)
  if tex == nil:
    if ui.texts.len >= 256:
      for t in ui.texts.values: t.close()
      ui.texts.clear()
    let s = ui.font.renderText(message, color)
    try: tex = ui.window.newTexture(s)
    finally: s.close()
    ui.texts[key] = tex
  let sz = tex.size()
  tex.blit(r.x.int.float+5, r.y.int.float+max(0, (r.h.int-sz.h) div 2).float,
           sz.w.float, sz.h.float)

proc interact(ui: Ui, id: Hash, r: Rect): bool =
  let clip = ui.layouts[^1].clip
  ui.lastId = id
  ui.lastRect = r
  ui.order.add id
  let over = r.contains(ui.input[].mouse) and clip.contains(ui.input[].mouse)
  if over:
    ui.hot = id
    ui.mouseUsed = true
  if over and ui.input[].mousePressed(Left.ord):
    ui.active = id
    ui.focus = id
    ui.keyboardUsed = true
    discard captureMouse(true)
  if ui.active == id:
    ui.mouseUsed = true
    if ui.input[].mouseReleased(Left.ord):
      result = over
      ui.active = 0
      discard captureMouse(false)
  if ui.focus == id and (ui.input[].pressed(keyEnter) or ui.input[].pressed(keySpace)):
    result = true
    ui.keyboardUsed = true

proc style(ui: Ui, id: Hash): Color =
  if ui.active == id: ui.theme.active
  elif ui.hot == id: ui.theme.hover
  else: ui.theme.panel

template label*(message: string) =
  ## show a line of text
  block:
    let r = uiCtx.allocate()
    uiCtx.caption(message, r, uiCtx.theme.text)

proc uiButton(ui: Ui, name: string): bool {.discardable.} =
  let id = ui.widgetId(name)
  let r = ui.allocate()
  result = ui.interact(id, r)
  ui.box(r, ui.style(id))
  if ui.focus == id: draw.rectangle(ui.window, ui.theme.accent, r)
  ui.caption(name, r, ui.theme.text)
template button*(name: string): bool =
  ## report when the user activates this control
  uiButton(uiCtx, name)

proc uiCheck(ui: Ui, name: string, value: var bool): bool {.discardable.} =
  let id = ui.widgetId(name)
  let r = ui.allocate()
  if ui.interact(id,r):
    value = not value
    result = true
  ui.box(r, ui.style(id))
  let mark = rect(r.x.int+4, r.y.int+4, max(1,r.h.int-8), max(1,r.h.int-8))
  ui.box(mark, if value: ui.theme.accent else: ui.theme.border)
  ui.caption(name, rect(mark.x.int+mark.w.int+3,r.y.int,r.w.int,r.h.int), ui.theme.text)
template checkbox*(name: string, value: var bool): bool =
  ## toggle a boolean and report changes
  uiCheck(uiCtx, name, value)

proc uiRadio(ui: Ui, name: string, selected: bool): bool {.discardable.} =
  let id = ui.widgetId(name)
  let r = ui.allocate()
  result = ui.interact(id,r)
  ui.box(r, ui.style(id))
  let mark = rect(r.x.int+5,r.y.int+5,max(1,r.h.int-10),max(1,r.h.int-10))
  draw.circle(ui.window, if selected: ui.theme.accent else: ui.theme.border,
    vec2(mark.x.int+mark.w.int div 2, mark.y.int+mark.h.int div 2), mark.w.int div 2, true)
  ui.caption(name,rect(r.x.int+r.h.int,r.y.int,r.w.int,r.h.int),ui.theme.text)
template radioButton*(name: string, selected: bool): bool =
  ## report activation so the caller can select this option
  uiRadio(uiCtx,name,selected)

proc uiSlider(ui: Ui, name: string, value: var float, low, high: float): bool {.discardable.} =
  if not (low < high) or classify(low) in {fcNan,fcInf,fcNegInf} or classify(high) in {fcNan,fcInf,fcNegInf}:
    raise newException(ValueError, "Slider range must be finite and increasing")
  let id = ui.widgetId(name)
  let r = ui.allocate()
  # remember the drag before interact clears capture on release
  let dragging = ui.active == id or (r.contains(ui.input[].mouse) and
    ui.layouts[^1].clip.contains(ui.input[].mouse) and ui.input[].mousePressed(Left.ord))
  discard ui.interact(id,r)
  let old = value
  if ui.active == id or (dragging and ui.hot == id and ui.input[].mouseReleased(Left.ord)):
    value = low + clamp((ui.input[].mouse.x-r.x.float)/max(1,r.w.int).float,0.0,1.0)*(high-low)
  if ui.focus == id:
    if ui.input[].pressed(keyLeft): value -= (high-low)/100
    if ui.input[].pressed(keyRight): value += (high-low)/100
  if classify(value) in {fcNan,fcInf,fcNegInf}: value = low
  value = clamp(value,low,high)
  result = value != old
  ui.box(r,ui.style(id))
  let fraction = (value-low)/(high-low)
  let fill = rect(r.x.int,r.y.int,round(r.w.float*fraction).int,r.h.int)
  if fill.w > 0: ui.box(fill,ui.theme.active)
  ui.caption(name & "  " & formatFloat(value,ffDecimal,2),r,ui.theme.text)
template slider*(name: string, value: var float, low, high: float): bool =
  ## adjust a number between two limits and report changes
  uiSlider(uiCtx,name,value,low,high)

proc uiProgress(ui: Ui, name: string, fraction: float) =
  let r = ui.allocate()
  let f = if classify(fraction) in {fcNan,fcInf,fcNegInf}: 0.0 else: clamp(fraction,0.0,1.0)
  ui.box(r,ui.theme.panel)
  if f > 0: ui.box(rect(r.x.int,r.y.int,round(r.w.float*f).int,r.h.int),ui.theme.active)
  ui.caption(name,r,ui.theme.text)
template progressBar*(name: string, fraction: float) =
  ## show progress as a fraction of the full width
  uiProgress(uiCtx,name,fraction)
template separator*() =
  ## draw a line between controls
  block:
    let r = uiCtx.allocate(height=2)
    draw.rectangle(uiCtx.window,uiCtx.theme.border,r,true)

proc pushLayout(ui: Ui, name: string, area: Rect, horizontal, scrollable: bool): Hash =
  let id = ui.widgetId(name)
  let clip = intersection(ui.layouts[^1].clip, area)
  var offset = if scrollable: ui.scrolls.getOrDefault(id) else: 0
  if scrollable and clip.contains(ui.input[].mouse):
    offset = max(0, offset - round(ui.input[].wheel.y * ui.theme.rowHeight.float * 2).int)
    ui.scrolls[id] = offset
    if ui.input[].wheel.y != 0: ui.mouseUsed = true
  ui.window.setClip(clip)
  ui.layouts.add Layout(area:area, clip:clip, horizontal:horizontal, scroll:offset, id:id)
  id

proc popLayout(ui: Ui, scrollable: bool) =
  if ui.layouts.len <= 1: raise newException(ValueError, "Unbalanced UI layout")
  let l = ui.layouts.pop()
  if scrollable:
    let content = l.y + 2*ui.theme.padding
    ui.scrolls[l.id] = clamp(l.scroll, 0, max(0, content-l.area.h.int))
  if ui.layouts.len == 1: ui.window.clearClip()
  else: ui.window.setClip(ui.layouts[^1].clip)

template panel*(name: string, area: Rect, body: untyped) =
  ## group and clip controls inside a rectangle
  block:
    let uiArea = area
    uiCtx.box(uiArea, uiCtx.theme.background)
    discard uiCtx.pushLayout(name, uiArea, false, false)
    try:
      label(name)
      body
    finally: uiCtx.popLayout(false)

template scrollPanel*(name: string, area: Rect, body: untyped) =
  ## let the wheel move content inside a clipped panel
  block:
    let uiArea = area
    uiCtx.box(uiArea, uiCtx.theme.background)
    discard uiCtx.pushLayout(name, uiArea, false, true)
    try:
      label(name)
      body
    finally: uiCtx.popLayout(true)

template row*(rowHeight: int, body: untyped) =
  ## arrange children side by side
  block:
    let uiArea = uiCtx.allocate(height=rowHeight)
    discard uiCtx.pushLayout("row", uiArea, true, false)
    try: body
    finally: uiCtx.popLayout(false)

template column*(columnHeight: int, body: untyped) =
  ## stack children vertically
  block:
    let uiArea = uiCtx.allocate(height=columnHeight)
    discard uiCtx.pushLayout("column", uiArea, false, false)
    try: body
    finally: uiCtx.popLayout(false)

template idScope*(name: string, body: untyped) =
  ## give repeated controls a distinct identity
  block:
    let uiArea = uiCtx.layouts[^1].area
    let oldLayout = uiCtx.layouts[^1]
    uiCtx.layouts.add oldLayout
    uiCtx.layouts[^1].id = uiCtx.widgetId(name)
    try: body
    finally:
      let finalLayout = uiCtx.layouts.pop()
      uiCtx.layouts[^1].x = finalLayout.x
      uiCtx.layouts[^1].y = finalLayout.y

template collapsible*(name: string, expanded: var bool, body: untyped) =
  ## toggle whether the enclosed controls appear
  block:
    if button(name & (if expanded: "  -" else: "  +")): expanded = not expanded
    if expanded: body

proc editField(ui: Ui, id: Hash, r: Rect, value: var string): bool {.discardable.} =
  discard ui.interact(id, r)
  let old = value
  var chars = value.toRunes()
  let inp = ui.input
  if ui.focus == id:
    if ui.editing != id:
      ui.editing = id
      ui.cursor = chars.len
      ui.selection = ui.cursor
    ui.cursor = clamp(ui.cursor, 0, chars.len)
    ui.selection = clamp(ui.selection, 0, chars.len)
    if ui.hot == id and inp[].mousePressed(Left.ord):
      let target = max(0.0, inp[].mouse.x-r.x.float-5)
      var best = 0
      for i in 1..chars.len:
        let width = ui.font.measure($chars[0..<i]).w.float
        if width > target: break
        best = i
      ui.cursor = best
      ui.selection = best
    let ctrl = inp[].held(keyLeftControl) or inp[].held(keyRightControl)
    let shift = inp[].held(keyLeftShift) or inp[].held(keyRightShift)
    if ctrl and inp[].pressed(keyA):
      ui.selection = 0
      ui.cursor = chars.len
    if inp[].pressed(keyLeft) or inp[].pressed(keyRight) or inp[].pressed(keyHome) or inp[].pressed(keyEnd):
      if inp[].pressed(keyLeft): ui.cursor = max(0, ui.cursor-1)
      if inp[].pressed(keyRight): ui.cursor = min(chars.len, ui.cursor+1)
      if inp[].pressed(keyHome): ui.cursor = 0
      if inp[].pressed(keyEnd): ui.cursor = chars.len
      if not shift: ui.selection = ui.cursor
    var insertion = inp[].text
    if ctrl:
      insertion = ""
      if inp[].pressed(keyC) or inp[].pressed(keyX):
        let a = min(ui.cursor, ui.selection)
        let b = max(ui.cursor, ui.selection)
        if a < b: discard clipboardSet(($chars[a..<b]).cstring)
      if inp[].pressed(keyV):
        let raw = clipboardGet()
        if raw != nil:
          insertion = $raw
          sdlFree(cast[pointer](raw))
    let erase = inp[].pressed(keyBackspace) or inp[].pressed(keyDelete) or
                (ctrl and inp[].pressed(keyX))
    if erase or insertion.len > 0:
      var a = min(ui.cursor, ui.selection)
      var b = max(ui.cursor, ui.selection)
      if a == b and erase:
        if inp[].pressed(keyBackspace): a = max(0, a-1)
        if inp[].pressed(keyDelete): b = min(chars.len, b+1)
      let added = insertion.replace("\n", "").replace("\r", "").toRunes()
      chars = chars[0..<a] & added & chars[b..<chars.len]
      ui.cursor = a+added.len
      ui.selection = ui.cursor
      value = $chars
    ui.keyboardUsed = true
  ui.box(r, ui.style(id))
  if ui.focus == id: draw.rectangle(ui.window, ui.theme.accent, r)
  ui.caption(value, r, ui.theme.text)
  if ui.focus == id:
    let prefix = if ui.cursor > 0: $chars[0..<min(ui.cursor, chars.len)] else: ""
    let offset = if prefix.len == 0: 0 else: ui.font.measure(prefix).w
    let x = min(r.x.int+r.w.int-2, r.x.int+5+offset)
    draw.line(ui.window, ui.theme.accent, vec2(x,r.y.int+4), vec2(x,r.y.int+r.h.int-4))
  result = value != old

template textField*(name: string, value: var string): bool =
  ## edit a string and report changes
  block:
    label(name)
    let fieldId = uiCtx.widgetId("field:" & name)
    editField(uiCtx, fieldId, uiCtx.allocate(), value)

proc numberField(ui: Ui, name: string, value: var float, low, high: float): bool {.discardable.} =
  if not (low <= high) or classify(low) in {fcNan,fcInf,fcNegInf} or classify(high) in {fcNan,fcInf,fcNegInf}:
    raise newException(ValueError, "Invalid numeric input range")
  let id = ui.widgetId("number:" & name)
  ui.caption(name, ui.allocate(), ui.theme.text)
  var buffer = if ui.numberId == id: ui.numberBuffer else: $value
  let before = value
  if editField(ui, id, ui.allocate(), buffer):
    try:
      let parsed = parseFloat(buffer)
      if classify(parsed) notin {fcNan,fcInf,fcNegInf}: value = clamp(parsed, low, high)
    except ValueError: discard
  if ui.focus == id:
    ui.numberId = id
    ui.numberBuffer = buffer
  value != before

template numericInput*(name: string, value: var float, low, high: float): bool =
  ## edit a number within the given limits
  numberField(uiCtx, name, value, low, high)

proc dropdownField(ui: Ui, name: string, selected: var int, choices: openArray[string]): bool {.discardable.} =
  let id = ui.widgetId("dropdown:" & name)
  let r = ui.allocate()
  if ui.interact(id, r):
    ui.opened = if ui.opened == id: 0 else: id
  ui.box(r, ui.style(id))
  let current = if selected in 0..<choices.len: choices[selected] else: "—"
  ui.caption(name & ": " & current & "  v", r, ui.theme.text)
  if ui.opened == id:
    for i, choice in choices:
      let optionId = ui.widgetId("option:" & $id & ":" & $i)
      let optionRect = ui.allocate()
      let clicked = ui.interact(optionId, optionRect)
      ui.box(optionRect, ui.style(optionId))
      ui.caption(choice, optionRect, ui.theme.text)
      if clicked:
        result = selected != i
        selected = i
        ui.opened = 0
        break

template dropdown*(name: string, selected: var int, choices: untyped): bool =
  ## select an item by index
  dropdownField(uiCtx, name, selected, choices)

template tooltip*(message: string) =
  ## explain the previous control on hover
  block:
    if uiCtx.hot != 0 and uiCtx.hot == uiCtx.lastId:
      let uiTip = rect(uiCtx.lastRect.x.int+8, uiCtx.lastRect.y.int+uiCtx.lastRect.h.int,
                       max(80, message.len*9+12), uiCtx.theme.rowHeight)
      uiCtx.box(uiTip, uiCtx.theme.active)
      uiCtx.caption(message, uiTip, uiCtx.theme.text)

proc fractionOf(v, lo, hi: float): float =
  if hi == lo: return 0.5
  let scale = max(abs(lo), abs(hi))
  if scale == 0: return 0.5
  clamp((v/scale-lo/scale)/(hi/scale-lo/scale), 0.0, 1.0)

proc graph(ui: Ui, name: string, values: openArray[float], kind: int, bins: int) =
  let r = ui.allocate(height=120)
  ui.box(r,ui.theme.panel)
  ui.caption(name,rect(r.x.int,r.y.int,r.w.int,ui.theme.rowHeight),ui.theme.text)
  let x0 = r.x.int+5
  let y0 = r.y.int+ui.theme.rowHeight
  let w = max(1,r.w.int-10)
  let h = max(1,r.h.int-ui.theme.rowHeight-5)
  var lo = Inf
  var hi = -Inf
  for v in values:
    if classify(v) notin {fcNan,fcInf,fcNegInf}:
      lo = min(lo,v)
      hi = max(hi,v)
  if lo == Inf: return
  if kind == 2:
    let n = clamp(bins,1,w)
    var counts = newSeq[int](n)
    for v in values:
      if classify(v) notin {fcNan,fcInf,fcNegInf}:
        let fraction = if hi == lo: 0.0 else: fractionOf(v,lo,hi)
        let index = clamp(int(fraction*n.float),0,n-1)
        inc counts[index]
    var maxCount = 1
    for c in counts: maxCount = max(maxCount,c)
    for i,c in counts:
      let bh = round(c.float/maxCount.float*h.float).int
      let x = x0+i*w div n
      let right = x0+(i+1)*w div n
      if bh > 0: draw.rectangle(ui.window,ui.theme.accent,rect(x,y0+h-bh,max(1,right-x-1),bh),true)
    return
  let count = min(values.len,w)
  var previous = vec2(0,0)
  var havePrevious = false
  for i in 0..<count:
    let index = if count <= 1: 0 else: i*(values.len-1) div (count-1)
    let v = values[index]
    if classify(v) in {fcNan,fcInf,fcNegInf}:
      havePrevious = false
      continue
    let f = fractionOf(v,lo,hi)
    let x = x0+(if count <= 1: 0 else: i*(w-1) div (count-1))
    let y = y0+h-1-round(f*(h-1).float).int
    let p = vec2(x,y)
    if kind == 1:
      let bh = max(1,round(f*h.float).int)
      let bw = max(1,w div max(1,count)-1)
      draw.rectangle(ui.window,ui.theme.accent,rect(x,y0+h-bh,bw,bh),true)
    elif havePrevious: draw.line(ui.window,ui.theme.accent,previous,p)
    previous = p
    havePrevious = true

template plot*(name: string, values: untyped) =
  ## draw a line through samples in order
  graph(uiCtx,name,values,0,0)
template barGraph*(name: string, values: untyped) =
  ## draw bars for the supplied values
  graph(uiCtx,name,values,1,0)
template histogram*(name: string, values: untyped, bins = 16) =
  ## group samples by value and show their counts
  graph(uiCtx,name,values,2,bins)
template performanceGraph*(name: string, values: untyped) =
  ## plot a history supplied by the caller
  graph(uiCtx,name,values,0,0)
template statistic*(name: string, value: untyped) =
  ## show a name beside its current value
  label(name & ": " & $value)

proc colorField(ui: Ui, name: string, value: var Color): bool {.discardable.} =
  ui.caption(name,ui.allocate(),ui.theme.text)
  var channels = [value.r.float,value.g.float,value.b.float,value.a.float]
  for i,channel in ["R","G","B","A"]:
    discard uiSlider(ui,name & " " & channel,channels[i],0,255)
  let next = rgb(round(channels[0]).uint8,round(channels[1]).uint8,
                 round(channels[2]).uint8,round(channels[3]).uint8)
  result = next.r != value.r or next.g != value.g or next.b != value.b or next.a != value.a
  value = next
template colorPicker*(name: string, value: var Color): bool =
  ## edit color channels and report changes
  colorField(uiCtx,name,value)

template figAutoUi*(state, owner, events, commands: untyped) =
  ## open the default frame only when the first widget asks for it
  block:
    template uiCtx: untyped {.inject.} =
      block:
        if state == nil:
          state = initUi()
          let owned = state
          onGameClose(proc() = owned.close())
        if not state.inFrame: beginUi(state, owner, events)
        state
    try: commands
    finally:
      if state != nil and state.inFrame: endUi(state)
