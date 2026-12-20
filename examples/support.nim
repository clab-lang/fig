## share paths and run limits between examples

import std/[os, strutils]
proc frameBudget*(): int =
  ## pass --frames:N for automated smoke runs. zero means unlimited.
  for arg in commandLineParams():
    if arg.startsWith("--frames:"): return parseInt(arg[9..^1])
  0
