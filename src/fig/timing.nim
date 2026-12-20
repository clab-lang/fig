## measure frame time and schedule simulation steps and timers

import std/math
import ./core
proc ticksRaw(): uint64 {.importc: "SDL_GetTicksNS", header: "<SDL3/SDL.h>".}
proc delayRaw(ns: uint64) {.importc: "SDL_DelayPrecise", header: "<SDL3/SDL.h>".}

type
  FrameClock* = object
    last, deadline, period: uint64
    elapsed: float64
    frames: int
    fps*: float64
  FixedStep* = object
    step*, accumulator*, dropped*: float64
    maxSteps*: int
  Timer = object
    id: int
    due, interval: float64
    repeat: bool
  Timers* = object
    now: float64
    nextId: int
    items: seq[Timer]

proc seconds*(): float64 =
  ## read the sdl clock in seconds
  ticksRaw().float64 / 1e9
proc initClock*(fps = 0.0): FrameClock =
  ## set a frame limit or use zero for unlimited speed
  if fps < 0 or fps > 10000 or classify(fps) in {fcNan,fcInf,fcNegInf}:
    raise newException(FigError,"FPS must be between 0 and 10000")
  result.last = ticksRaw()
  result.deadline = result.last
  if fps > 0: result.period = max(1'u64,(1e9/fps).uint64)
proc tick*(clock: var FrameClock): float64 =
  ## limit the frame rate if configured and return elapsed seconds.
  if clock.period > 0:
    clock.deadline += clock.period
    let now = ticksRaw()
    if now < clock.deadline: delayRaw(clock.deadline-now)
    elif now-clock.deadline > clock.period: clock.deadline = now
  let now = ticksRaw()
  result = (now-clock.last).float64 / 1e9
  clock.last = now
  clock.elapsed += result
  inc clock.frames
  if clock.elapsed >= 0.5:
    clock.fps = clock.frames.float64/clock.elapsed
    clock.elapsed = 0
    clock.frames = 0

proc initFixedStep*(hz = 60.0,maxSteps = 8): FixedStep =
  ## choose a fixed tick rate and a limit for slow frames
  if hz <= 0 or classify(hz) in {fcNan,fcInf,fcNegInf} or maxSteps <= 0:
    raise newException(FigError,"Fixed step requires finite positive Hz and maxSteps")
  FixedStep(step:1/hz,maxSteps:maxSteps)
proc advance*(f: var FixedStep,dt: float64): int =
  ## return the number of simulation steps due. excess whole steps are dropped.
  if f.step <= 0 or f.maxSteps <= 0 or classify(f.step) in {fcNan,fcInf,fcNegInf} or dt < 0 or classify(dt) in {fcNan,fcInf,fcNegInf}:
    raise newException(FigError,"Invalid fixed timestep or elapsed time")
  f.accumulator += dt
  # keep the fractional tick for the next frame
  let due = floor(f.accumulator/f.step + 1e-9)
  result = min(due,f.maxSteps.float64).int
  if due > f.maxSteps.float64: f.dropped += (due-f.maxSteps.float64)*f.step
  f.accumulator = max(0.0,f.accumulator-due*f.step)
proc alpha*(f: FixedStep): float64 =
  ## get the fraction of a tick left for interpolation
  f.accumulator/f.step

proc schedule*(t: var Timers,delay: float64,repeat = false): int =
  ## return an id for a delay in seconds
  if delay <= 0 or classify(delay) in {fcNan,fcInf,fcNegInf}:
    raise newException(FigError,"Timer delay must be finite and positive")
  if t.now+delay <= t.now:
    raise newException(FigError,"Timer delay is below clock precision")
  inc t.nextId
  result = t.nextId
  t.items.add Timer(id:result,due:t.now+delay,interval:delay,repeat:repeat)
proc cancel*(t: var Timers,id: int) =
  ## remove the timer with this id
  for i in countdown(t.items.high,0):
    if t.items[i].id == id: t.items.delete(i)
proc advance*(t: var Timers,dt: float64): seq[int] =
  ## return due timer IDs in registration order. recurring timers catch up.
  if dt < 0 or classify(dt) in {fcNan,fcInf,fcNegInf}:
    raise newException(FigError,"Timer elapsed time must be finite and nonnegative")
  t.now += dt
  var i = 0
  while i < t.items.len:
    var item = t.items[i]
    while item.due <= t.now + 1e-12:
      result.add item.id
      if not item.repeat: break
      let next = item.due + item.interval
      if next <= item.due: raise newException(FigError,"Recurring timer exceeded clock precision")
      item.due = next
    if not item.repeat and item.due <= t.now + 1e-12:
      t.items.delete(i)
    else:
      t.items[i] = item
      inc i
