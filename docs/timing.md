# Timing

Call initClock(60) and tick once per frame to limit to approximately 60 FPS. A zero limit returns elapsed time without sleeping. dt and timer intervals are seconds. fps updates every half second.

For deterministic simulation, initialize a FixedStep and call advance(dt). Run the simulation that many times using its step value. alpha gives the remaining fraction for interpolation. Excess steps beyond maxSteps are discarded and counted in dropped.

Timers advance with application time. schedule returns an ID, cancel removes it, and advance returns due IDs. Recurring timers catch up after long frames. initialize(headless=true) starts without video and supports CPU surfaces and simulation utilities.
