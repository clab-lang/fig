#ifndef FIG_BRIDGE_H
#define FIG_BRIDGE_H
#include <SDL3/SDL.h>
#include <stdint.h>
#include <math.h>
typedef struct { uint8_t r,g,b,a; } FigColor;
typedef struct { int x,y,w,h; } FigRect;
typedef struct { float x,y; } FigPoint;
static inline SDL_Rect fig_rect(FigRect r) { SDL_Rect s={r.x,r.y,r.w,r.h}; return s; }
static inline SDL_Color fig_color(FigColor c) { SDL_Color s={c.r,c.g,c.b,c.a}; return s; }
static inline void *fig_window(int w,int h,const char *title,int flags) {
  SDL_WindowFlags f=SDL_WINDOW_HIGH_PIXEL_DENSITY;
  if(flags&1) f|=SDL_WINDOW_RESIZABLE;
  if(flags&2) f|=SDL_WINDOW_HIDDEN;
  if(flags&4) f|=SDL_WINDOW_FULLSCREEN;
  return SDL_CreateWindow(title,w,h,f);
}
static inline void *fig_renderer(void *w) { return SDL_CreateRenderer(w,NULL); }
static inline void fig_destroy(int kind,void *p) {
  switch(kind) {
    case 1: SDL_DestroyWindow(p); break;
    case 2: SDL_DestroyRenderer(p); break;
    case 3: SDL_DestroySurface(p); break;
    case 4: SDL_DestroyTexture(p); break;
  }
}
static inline bool fig_draw_color(void *r,FigColor c) { return SDL_SetRenderDrawColor(r,c.r,c.g,c.b,c.a); }
static inline bool fig_surface_fill(void *s,FigColor c,const FigRect *rect) {
  SDL_Rect r; if(rect) r=fig_rect(*rect);
  return SDL_FillSurfaceRect(s,rect?&r:NULL,SDL_MapSurfaceRGBA(s,c.r,c.g,c.b,c.a));
}
static inline void *fig_surface(int w,int h) { return SDL_CreateSurface(w,h,SDL_PIXELFORMAT_RGBA32); }
static inline int fig_surface_w(void *s) { return ((SDL_Surface*)s)->w; }
static inline int fig_surface_h(void *s) { return ((SDL_Surface*)s)->h; }
static inline bool fig_read(void *s,int x,int y,FigColor *c) { return SDL_ReadSurfacePixel(s,x,y,&c->r,&c->g,&c->b,&c->a); }
static inline bool fig_write(void *s,int x,int y,FigColor c) { return SDL_WriteSurfacePixel(s,x,y,c.r,c.g,c.b,c.a); }
static inline bool fig_blit(void *s,const FigRect *src,void *d,const FigRect *dst) {
  SDL_Rect a,b; if(src) a=fig_rect(*src); if(dst) b=fig_rect(*dst);
  return SDL_BlitSurface(s,src?&a:NULL,d,dst?&b:NULL);
}
static inline bool fig_clip(void *s,const FigRect *rect) {
  SDL_Rect r; if(rect) r=fig_rect(*rect);
  return SDL_SetSurfaceClipRect(s,rect?&r:NULL);
}
static inline bool fig_surface_alpha(void *s,uint8_t a) { return SDL_SetSurfaceAlphaMod(s,a) && SDL_SetSurfaceBlendMode(s,SDL_BLENDMODE_BLEND); }
static inline void *fig_texture(void *r,void *s) {
  SDL_Texture *t=SDL_CreateTextureFromSurface(r,s);
  if(t) SDL_SetTextureBlendMode(t,SDL_BLENDMODE_BLEND);
  return t;
}
static inline bool fig_texture_draw(void *r,void *t,const FigRect *src,float x,float y,float w,float h,double angle,int flip) {
  SDL_FRect a,b={x,y,w,h}; if(src) { a.x=src->x; a.y=src->y; a.w=src->w; a.h=src->h; }
  return SDL_RenderTextureRotated(r,t,src?&a:NULL,&b,angle,NULL,(SDL_FlipMode)flip);
}
static inline bool fig_logical(void *r,int w,int h) {
  return SDL_SetRenderLogicalPresentation(r,w,h,w&&h?SDL_LOGICAL_PRESENTATION_LETTERBOX:SDL_LOGICAL_PRESENTATION_DISABLED);
}
static inline bool fig_render_clip(void *r,const FigRect *rect) {
  SDL_Rect a; if(rect) a=fig_rect(*rect);
  return SDL_SetRenderClipRect(r,rect?&a:NULL);
}
#endif
