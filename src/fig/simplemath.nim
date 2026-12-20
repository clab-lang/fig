## explicit, reproducible math helpers for simulations.
import std/[math, random]
import ./[geometry, colors]

type RandomSource* = object
  rng: Rand

proc initRandom*(seed: int64): RandomSource =
  ## seed an independent repeatable sequence
  RandomSource(rng: initRand(seed))

proc randomValue*(rng: var RandomSource, low = 0.0, high = 1.0): float64 =
  ## sample a number within the given limits
  if not (low <= high) or classify(low) in {fcNan, fcInf, fcNegInf} or
      classify(high) in {fcNan, fcInf, fcNegInf}:
    raise newException(ValueError, "Random range must be finite and ordered")
  if low == high: return low
  rng.rng.rand(low .. high)

proc randomPosition*(rng: var RandomSource, width, height: float32): Vec2 =
  ## sample a point inside the given dimensions
  if not (width >= 0 and height >= 0):
    raise newException(ValueError, "Random position dimensions must be nonnegative")
  vec2(rng.randomValue(0, width.float64), rng.randomValue(0, height.float64))

proc randomDirection*(rng: var RandomSource): Vec2 =
  ## choose a unit vector from a random angle
  let a = rng.randomValue(0, 2*PI)
  vec2(cos(a), sin(a))

func angle*(v: Vec2): float32 =
  ## direction in radians, measured from positive X.
  arctan2(v.y, v.x)

func direction*(radians: float32): Vec2 =
  ## convert radians to a unit vector
  vec2(cos(radians), sin(radians))

func mapRange*(value, sourceMin, sourceMax, targetMin, targetMax: float64): float64 =
  ## preserve the relative position when changing scales
  if sourceMin == sourceMax:
    raise newException(ValueError, "Source range must have nonzero length")
  targetMin + (value-sourceMin)/(sourceMax-sourceMin)*(targetMax-targetMin)

func radians*(degrees: float64): float64 =
  ## convert degrees to radians
  degrees*PI/180
func degrees*(radians: float64): float64 =
  ## convert radians to degrees
  radians*180/PI
