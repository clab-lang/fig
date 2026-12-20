## find native libraries installed by homebrew on macos

when defined(macosx):
  import std/[os, strutils]

  const
    pkgC = gorgeEx("pkg-config --cflags sdl3 sdl3-ttf 2>/dev/null")
    pkgL = gorgeEx("pkg-config --libs sdl3 sdl3-ttf 2>/dev/null")
    brewSdl = gorgeEx("brew --prefix sdl3 2>/dev/null")
    brewTtf = gorgeEx("brew --prefix sdl3_ttf 2>/dev/null")

  when pkgC.exitCode == 0 and pkgL.exitCode == 0:
    {.passC: pkgC.output.strip().}
    {.passL: pkgL.output.strip().}
  elif brewSdl.exitCode == 0 and brewTtf.exitCode == 0:
    const
      sdlPrefix = brewSdl.output.strip()
      ttfPrefix = brewTtf.output.strip()
    {.passC: "-I\"" & sdlPrefix / "include" & "\" -I\"" & ttfPrefix / "include" & "\"".}
    {.passL: "-L\"" & sdlPrefix / "lib" & "\" -L\"" & ttfPrefix / "lib" & "\"".}
  else:
    const homebrewPrefix =
      when dirExists("/opt/homebrew/opt/sdl3") and dirExists("/opt/homebrew/opt/sdl3_ttf"):
        "/opt/homebrew"
      elif dirExists("/usr/local/opt/sdl3") and dirExists("/usr/local/opt/sdl3_ttf"):
        "/usr/local"
      else: ""
    when homebrewPrefix.len > 0:
      const sdl = homebrewPrefix / "opt" / "sdl3"
      const ttf = homebrewPrefix / "opt" / "sdl3_ttf"
      {.passC: "-I\"" & sdl / "include" & "\" -I\"" & ttf / "include" & "\"".}
      {.passL: "-L\"" & sdl / "lib" & "\" -L\"" & ttf / "lib" & "\"".}
    else:
      {.error: "Fig needs SDL3 and SDL3_ttf. Install them with Homebrew or provide their pkg-config files.".}
