## Private SDL3 bindings. Public modules own the native handles.
{.passC: "-DSDL_MAIN_HANDLED".}
{.passL: "-lSDL3".}
const sdl = "<SDL3/SDL.h>"
proc setMainReady*() {.importc: "SDL_SetMainReady", header: "<SDL3/SDL_main.h>".}
proc initSDL*(flags: uint32): bool {.importc: "SDL_Init", header: sdl.}
proc quitSDL*() {.importc: "SDL_Quit", header: sdl.}
proc sdlError*(): cstring {.importc: "SDL_GetError", header: sdl.}
proc sdlVersion*(): cint {.importc: "SDL_GetVersion", header: sdl.}
let initVideo* {.importc: "SDL_INIT_VIDEO", header: sdl.}: uint32
let initEvents* {.importc: "SDL_INIT_EVENTS", header: sdl.}: uint32
let initGamepad* {.importc: "SDL_INIT_GAMEPAD", header: sdl.}: uint32
