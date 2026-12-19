version = "0.1.0"
author = "Fig contributors"
description = "A little library for big ideas. Native 2D development for Nim."
license = "MIT"
srcDir = "src"
installExt = @["nim", "c", "h"]
requires "nim >= 2.0.0"

task test, "Run automated tests":
  exec "bash scripts/test.sh"
