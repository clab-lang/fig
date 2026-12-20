import std/math
import ./[core, native, colors, display]
{.compile: "media_bridge.c".}
{.passL: "-lSDL3_ttf".}
type
  Sound* = ref object
    h: Handle
  Voice* = ref object
    h: Handle
  Font* = ref object
    h: Handle
  Mixer* = object
    voices: seq[Voice]
    channels*: int
  TextAlign* = enum left, center, right
proc soundRaw(path: cstring): pointer {.importc: "fig_sound_load", cdecl.}
proc toneRaw(frequency,seconds: cfloat): pointer {.importc: "fig_tone", cdecl.}
proc voiceRaw(sound: pointer,repeats: cint,gain: cfloat): pointer {.importc: "fig_voice", cdecl.}
proc pauseRaw(v: pointer,pause: bool): bool {.importc: "fig_voice_pause", cdecl.}
proc gainRaw(v: pointer,gain: cfloat): bool {.importc: "fig_voice_gain", cdecl.}
proc stopRaw(v: pointer) {.importc: "fig_voice_stop", cdecl.}
proc doneRaw(v: pointer): bool {.importc: "fig_voice_done", cdecl.}
proc fontRaw(path: cstring,size: cfloat): pointer {.importc: "fig_font", cdecl.}
proc measureRaw(f: pointer,text: cstring,w,h: ptr cint): bool {.importc: "fig_measure", cdecl.}
proc textRaw(f: pointer,text: cstring,r,g,b,a: uint8): pointer {.importc: "fig_text", cdecl.}

proc close*(s: Sound) =
  if s != nil: s.h.close()
proc close*(v: Voice) =
  if v != nil: v.h.close()
proc close*(f: Font) =
  if f != nil: f.h.close()
proc loadSound*(path: string): Sound =
  requireInit()
  new(result)
  result.h = own(soundRaw(path.cstring),5,"Load WAV")
proc tone*(frequency,seconds: float): Sound =
  requireInit()
  if classify(frequency) in {fcNan,fcInf,fcNegInf} or classify(seconds) in {fcNan,fcInf,fcNegInf} or seconds < 1.0/44100:
    raise newException(FigError,"Tone frequency and duration must be finite, with at least one sample")
  new(result)
  result.h = own(toneRaw(frequency.cfloat,seconds.cfloat),5,"Create tone")
proc volumeCheck(gain: float) =
  if not (gain >= 0 and gain <= 1): raise newException(FigError,"Volume must be between 0 and 1")
proc play*(s: Sound,loops = 0,volume = 1.0): Voice =
  ## loops is the number of additional plays, or -1 for continuous playback.
  if loops < -1: raise newException(FigError,"Loops must be -1 or greater")
  volumeCheck(volume)
  new(result)
  result.h = own(voiceRaw(s.h.checked(),loops.cint,volume.cfloat),6,"Play sound")
proc pause*(v: Voice) = check(pauseRaw(v.h.checked(),true),"Pause voice")
proc resume*(v: Voice) = check(pauseRaw(v.h.checked(),false),"Resume voice")
proc stop*(v: Voice) = stopRaw(v.h.checked())
proc finished*(v: Voice): bool = v == nil or v.h.p == nil or doneRaw(v.h.p)
proc setVolume*(v: Voice,volume: float) =
  volumeCheck(volume)
  check(gainRaw(v.h.checked(),volume.cfloat),"Set voice volume")
proc initMixer*(channels = 16): Mixer =
  if channels <= 0: raise newException(FigError,"Channel count must be positive")
  Mixer(channels:channels)
proc update*(m: var Mixer) =
  var i = 0
  while i < m.voices.len:
    if m.voices[i].finished:
      m.voices[i].close()
      m.voices.delete(i)
    else: inc i
proc play*(m: var Mixer,s: Sound,loops = 0,volume = 1.0): Voice =
  m.update()
  if m.channels <= 0 or m.voices.len >= m.channels:
    raise newException(FigError,"No free audio channels")
  result = s.play(loops,volume)
  m.voices.add result
proc close*(m: var Mixer) =
  for v in m.voices: v.close()
  m.voices.setLen(0)
proc loadFont*(path: string,size: float): Font =
  requireInit()
  if not (size > 0): raise newException(FigError,"Font size must be positive")
  new(result)
  result.h = own(fontRaw(path.cstring,size.cfloat),7,"Open font")
proc measure*(f: Font,text: string): tuple[w,h: int] =
  var w,h: cint
  check(measureRaw(f.h.checked(),text.cstring,addr w,addr h),"Measure text")
  (w.int,h.int)
proc renderText*(f: Font,text: string,c: Color): Surface =
  adoptSurface(textRaw(f.h.checked(),text.cstring,c.r,c.g,c.b,c.a))
proc drawText*(w: Window,f: Font,text: string,c: Color,x,y: float,align = left) =
  let s = f.renderText(text,c)
  defer: s.close()
  let sz = s.size()
  let t = w.newTexture(s)
  defer: t.close()
  let dx = case align
    of left: x
    of center: x-sz.w.float/2
    of right: x-sz.w.float
  t.blit(dx,y,sz.w.float,sz.h.float)

type MusicPlayer* = object
  current: Voice
proc playMusic*(p: var MusicPlayer,s: Sound,loops = -1,volume = 1.0) =
  let next = s.play(loops,volume)
  if p.current != nil: p.current.close()
  p.current = next
proc pause*(p: MusicPlayer) =
  if p.current != nil: p.current.pause()
proc resume*(p: MusicPlayer) =
  if p.current != nil: p.current.resume()
proc setVolume*(p: MusicPlayer,volume: float) =
  if p.current != nil: p.current.setVolume(volume)
proc stop*(p: var MusicPlayer) =
  if p.current != nil:
    p.current.close()
    p.current = nil

proc fontDataRaw(data: pointer, length: csize_t, size: cfloat): pointer
  {.importc: "fig_font_data", cdecl.}
proc loadFontData*(data: string, size: float): Font =
  ## Copy font bytes into an owned SDL stream. The input may be released afterward.
  requireInit()
  if data.len == 0 or not (size > 0) or classify(size) in {fcNan, fcInf, fcNegInf}:
    raise newException(FigError, "Font data and a finite positive size are required")
  new(result)
  result.h = own(fontDataRaw(unsafeAddr data[0], data.len.csize_t, size.cfloat), 7, "Open font data")
