import std/[os, strutils]
proc frameBudget*(): int =
  ## Pass --frames:N for automated smoke runs. Zero means unlimited.
  for arg in commandLineParams():
    if arg.startsWith("--frames:"): return parseInt(arg[9..^1])
  0
