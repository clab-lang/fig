/* use the surface row stride when addressing individual pixels */
#ifndef FIG_PIXELS_H
#define FIG_PIXELS_H
#include <SDL3/SDL.h>
static inline void *fig_lock(void *p,int *pitch) {
 SDL_Surface *s=p;
 if(s->format!=SDL_PIXELFORMAT_RGBA32) { SDL_SetError("Surface must be RGBA32"); return NULL; }
 if(!SDL_LockSurface(s)) return NULL;
 *pitch=s->pitch; return s->pixels;
}
static inline void fig_unlock(void *p) { SDL_UnlockSurface(p); }
static inline bool fig_scaled(void *s,void *d,int smooth) {
 return SDL_BlitSurfaceScaled(s,NULL,d,NULL,smooth?SDL_SCALEMODE_LINEAR:SDL_SCALEMODE_NEAREST);
}
static inline bool fig_mod(void *s,Uint8 r,Uint8 g,Uint8 b) { return SDL_SetSurfaceColorMod(s,r,g,b); }
#endif
