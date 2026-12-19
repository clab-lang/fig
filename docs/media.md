# Audio and fonts

loadSound reads WAV into memory. play creates a Voice with independent volume and playback state. loops counts additional repetitions, and -1 repeats indefinitely. Pause, resume, stop or close the voice as needed. Voices own their playback data, so the source sound may be closed after play.

Mixer limits concurrent voices. Call update to reclaim finished channels and close the mixer before shutdown. MusicPlayer provides a single replaceable looping voice for WAV music. Audio is fully decoded in memory and copied per voice, so long tracks can consume substantial memory.

loadFont uses SDL3_ttf. measure returns UTF-8 text dimensions, renderText creates an owned surface, and drawText supports left, center and right alignment. Cache surfaces or textures for frequently drawn text. The example includes Noto Sans and its license.
