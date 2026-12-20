## Fixed-step and unpaced simulation clocks. Time values are seconds.
import std/math
import ./timing

type Simulation* = object
  fixed: FixedStep
  ticks: int64
  paused*: bool

proc initSimulation*(hz = 60.0, maxSteps = 8): Simulation =
  Simulation(fixed: initFixedStep(hz, maxSteps))

proc dt*(s: Simulation): float64 = s.fixed.step
proc tickCount*(s: Simulation): int64 = s.ticks
proc alpha*(s: Simulation): float64 = s.fixed.alpha
proc dropped*(s: Simulation): float64 = s.fixed.dropped
proc pause*(s: var Simulation) = s.paused = true
proc resume*(s: var Simulation) = s.paused = false

proc step*(s: var Simulation): bool {.discardable.} =
  ## Advance exactly once, even when paused.
  if s.fixed.step <= 0:
    raise newException(ValueError, "Initialize the simulation with initSimulation")
  inc s.ticks
  true

proc advance*(s: var Simulation): bool {.discardable.} =
  ## Advance one tick when running.
  if s.paused: false else: s.step()

proc advance*(s: var Simulation, elapsed: float64): int =
  ## Return the number of fixed steps to execute after elapsed real time.
  if s.paused: return 0
  result = s.fixed.advance(elapsed)
  s.ticks += result.int64

template simulate*(hz = 60.0, steps = 1, body: untyped) =
  ## Run an exact number of unpaced steps. dt and tick are local to the body.
  block:
    let figCount = steps
    if figCount < 0: raise newException(ValueError, "Steps must be nonnegative")
    var figSimulation = initSimulation(hz)
    for figIndex in 0..<figCount:
      figSimulation.step()
      let dt {.inject.} = figSimulation.dt
      let tick {.inject.} = figIndex
      body
