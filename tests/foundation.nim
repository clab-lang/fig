## check foundation

import std/unittest
import fig
suite "foundation":
  test "SDL version":
    check backendVersion().major == 3
  test "initialization is repeatable":
    initialize()
    initialize()
    shutdown()
    shutdown()
    initialize()
    shutdown()
