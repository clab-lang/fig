## play a tone through a mixer

import std/os
import fig
initialize(headless = true)
let beep = tone(440, 0.2)
var mixer = initMixer(4)
let voice = mixer.play(beep, volume = 0.2)
voice.pause()
voice.resume()
sleep(300)
mixer.update()
var music: MusicPlayer
music.playMusic(beep, loops = -1, volume = 0.1)
music.stop()
mixer.close()
beep.close()
shutdown()
