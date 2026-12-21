## private SDL3 bindings. public modules own the native handles.
when defined(macosx):
  import std/strutils
  # Homebrew's prefix is outside the default compiler search paths.
  const sdlCFlags = staticExec("pkg-config --cflags-only-I sdl3 sdl3-ttf").strip()
  const sdlLibFlags = staticExec("pkg-config --libs-only-L sdl3 sdl3-ttf").strip()
  {.passC: sdlCFlags.}
  {.passL: sdlLibFlags.}
{.passC: "-DSDL_MAIN_HANDLED".}
{.passL: "-lSDL3".}
const sdl* = "<SDL3/SDL.h>"
proc setMainReady*() {.importc: "SDL_SetMainReady", header: "<SDL3/SDL_main.h>".}
proc initSDL*(flags: uint32): bool {.importc: "SDL_Init", header: sdl.}
proc quitSDL*() {.importc: "SDL_Quit", header: sdl.}
proc sdlError*(): cstring {.importc: "SDL_GetError", header: sdl.}
proc sdlVersion*(): cint {.importc: "SDL_GetVersion", header: sdl.}
let initVideo* {.importc: "SDL_INIT_VIDEO", header: sdl.}: uint32
let initEvents* {.importc: "SDL_INIT_EVENTS", header: sdl.}: uint32
let initGamepad* {.importc: "SDL_INIT_GAMEPAD", header: sdl.}: uint32

import std/os
const bridgeDir = currentSourcePath().parentDir
{.passC: "-I\"" & bridgeDir & "\"".}
const bridge* = "bridge.h"
type
  Color* {.importc: "FigColor", header: bridge, bycopy.} = object
    r*, g*, b*, a*: uint8
  Rect* {.importc: "FigRect", header: bridge, bycopy.} = object
    x*, y*, w*, h*: cint
  Point* {.importc: "FigPoint", header: bridge, bycopy.} = object
    x*, y*: cfloat

proc destroy*(kind: cint, p: pointer) {.importc: "fig_destroy", header: bridge.}
proc window*(w,h: cint, title: cstring, flags: cint): pointer {.importc: "fig_window", header: bridge.}
proc renderer*(w: pointer): pointer {.importc: "fig_renderer", header: bridge.}
proc surface*(w,h: cint): pointer {.importc: "fig_surface", header: bridge.}
proc surfaceW*(s: pointer): cint {.importc: "fig_surface_w", header: bridge.}
proc surfaceH*(s: pointer): cint {.importc: "fig_surface_h", header: bridge.}
proc surfaceFill*(s: pointer, c: Color, r: ptr Rect): bool {.importc: "fig_surface_fill", header: bridge.}
proc readPixel*(s: pointer,x,y: cint,c: ptr Color): bool {.importc: "fig_read", header: bridge.}
proc writePixel*(s: pointer,x,y: cint,c: Color): bool {.importc: "fig_write", header: bridge.}
proc blit*(s: pointer,src: ptr Rect,d: pointer,dst: ptr Rect): bool {.importc: "fig_blit", header: bridge.}
proc clip*(s: pointer,r: ptr Rect): bool {.importc: "fig_clip", header: bridge.}
proc surfaceAlpha*(s: pointer,a: uint8): bool {.importc: "fig_surface_alpha", header: bridge.}
proc texture*(r,s: pointer): pointer {.importc: "fig_texture", header: bridge.}
proc textureDraw*(r,t: pointer,src: ptr Rect,x,y,w,h: cfloat,angle: cdouble,flip: cint): bool {.importc: "fig_texture_draw", header: bridge.}
proc drawColor*(r: pointer,c: Color): bool {.importc: "fig_draw_color", header: bridge.}
proc logical*(r: pointer,w,h: cint): bool {.importc: "fig_logical", header: bridge.}
proc renderClip*(r: pointer,rect: ptr Rect): bool {.importc: "fig_render_clip", header: bridge.}
proc clear*(r: pointer): bool {.importc: "SDL_RenderClear", header: sdl.}
proc present*(r: pointer): bool {.importc: "SDL_RenderPresent", header: sdl.}
proc resize*(w: pointer,x,y: cint): bool {.importc: "SDL_SetWindowSize", header: sdl.}
proc title*(w: pointer,t: cstring): bool {.importc: "SDL_SetWindowTitle", header: sdl.}
proc fullscreen*(w: pointer,f: bool): bool {.importc: "SDL_SetWindowFullscreen", header: sdl.}
proc show*(w: pointer): bool {.importc: "SDL_ShowWindow", header: sdl.}
proc hide*(w: pointer): bool {.importc: "SDL_HideWindow", header: sdl.}
proc vsync*(r: pointer,n: cint): bool {.importc: "SDL_SetRenderVSync", header: sdl.}
proc windowId*(w: pointer): uint32 {.importc: "SDL_GetWindowID", header: sdl.}
proc windowSize*(w: pointer,x,y: ptr cint): bool {.importc: "SDL_GetWindowSize", header: sdl.}
proc pixelSize*(w: pointer,x,y: ptr cint): bool {.importc: "SDL_GetWindowSizeInPixels", header: sdl.}
proc pixelDensity*(w: pointer): cfloat {.importc: "SDL_GetWindowPixelDensity", header: sdl.}
proc renderScale*(r: pointer,x,y: cfloat): bool {.importc: "SDL_SetRenderScale", header: sdl.}
proc fromWindow*(r: pointer,x,y: cfloat,rx,ry: ptr cfloat): bool
  {.importc: "SDL_RenderCoordinatesFromWindow", header: sdl.}
proc toWindow*(r: pointer,x,y: cfloat,rx,ry: ptr cfloat): bool
  {.importc: "SDL_RenderCoordinatesToWindow", header: sdl.}
proc textureAlpha*(t: pointer,a: uint8): bool {.importc: "SDL_SetTextureAlphaMod", header: sdl.}
proc textureColor*(t: pointer,r,g,b: uint8): bool {.importc: "SDL_SetTextureColorMod", header: sdl.}
proc renderRect*(r: pointer,a: Rect): bool {.importc: "fig_render_rect", header: bridge.}
proc renderLine*(r: pointer,a,b: Point): bool {.importc: "fig_line", header: bridge.}
proc renderRects*(r: pointer,a: ptr Rect,n: cint): bool {.importc: "fig_rects", header: bridge.}
