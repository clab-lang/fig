## run the audio probe diagnostic for the original performance audit

import std/[os,json]
import fig
proc audioDriver(): cstring {.importc:"SDL_GetCurrentAudioDriver",header:"<SDL3/SDL.h>".}
initialize(headless=true)
let sound = tone(440,0.35)
let voice = sound.play(volume=0.2)
let start = seconds()
while not voice.finished() and seconds()-start < 5: sleep(20)
let done = voice.finished()
echo $(%*{"audio_driver": $audioDriver(),"completed":done,"elapsed_s":seconds()-start})
voice.close()
sound.close()
shutdown()
if not done: quit(1)
