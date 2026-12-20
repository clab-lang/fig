## export the core and simple tools used by ordinary games

import fig/[core, colors, display]
export core.FigError, core.initialize, core.shutdown, core.backendVersion
export colors
export display except backendWindow, adoptTexture, rendererPtr, windowPtr, surfacePtr, adoptSurface, belongsTo, beginAccess, endAccess
import fig/events
export events
import fig/[geometry, draw]
export geometry, draw
import fig/images
export images
import fig/timing
export timing
import fig/sprites
export sprites
import fig/media
export media

import fig/[camera, simplemath, simulate, simple]
export camera, simplemath, simulate, simple
