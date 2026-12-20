/* adapt sdl calls and event fields for the nim bindings */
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
void fig_media_destroy(int kind,void *p);
static inline void fig_destroy(int kind,void *p) {
  switch(kind) {
    case 1: SDL_DestroyWindow(p); break;
    case 2: SDL_DestroyRenderer(p); break;
    case 3: SDL_DestroySurface(p); break;
    case 4: SDL_DestroyTexture(p); break;
    case 5: case 6: case 7: fig_media_destroy(kind,p); break;
  }
}
static inline bool fig_draw_color(void *r,FigColor c) { return SDL_SetRenderDrawBlendMode(r,SDL_BLENDMODE_BLEND) && SDL_SetRenderDrawColor(r,c.r,c.g,c.b,c.a); }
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
static inline bool fig_logical_size(void *r,int *w,int *h) {
 SDL_RendererLogicalPresentation mode;
 if (!SDL_GetRenderLogicalPresentation(r,w,h,&mode)) return false;
 if (mode == SDL_LOGICAL_PRESENTATION_DISABLED) { *w=0; *h=0; }
 return true;
}
static inline bool fig_logical(void *r,int w,int h) {
  return SDL_SetRenderLogicalPresentation(r,w,h,w&&h?SDL_LOGICAL_PRESENTATION_LETTERBOX:SDL_LOGICAL_PRESENTATION_DISABLED);
}
static inline bool fig_render_clip(void *r,const FigRect *rect) {
  SDL_Rect a; if(rect) a=fig_rect(*rect);
  return SDL_SetRenderClipRect(r,rect?&a:NULL);
}

typedef struct {
 int kind, code, value, repeat;
 uint32_t window, device;
 uint64_t time;
 float x,y,dx,dy;
 const char *text;
} FigEvent;
static inline int fig_event(int wait,FigEvent *out) {
 SDL_Event e;
 if(!(wait<0?SDL_WaitEvent(&e):wait>0?SDL_WaitEventTimeout(&e,wait):SDL_PollEvent(&e))) return 0;
 /* convert only events for renderers that opted into logical coordinates */
 if(e.type == SDL_EVENT_MOUSE_MOTION || e.type == SDL_EVENT_MOUSE_BUTTON_DOWN ||
    e.type == SDL_EVENT_MOUSE_BUTTON_UP) {
   SDL_WindowID id = e.type == SDL_EVENT_MOUSE_MOTION ? e.motion.windowID : e.button.windowID;
   SDL_Window *window = SDL_GetWindowFromID(id);
   SDL_Renderer *renderer = window ? SDL_GetRenderer(window) : NULL;
   int w = 0, h = 0;
   SDL_RendererLogicalPresentation mode = SDL_LOGICAL_PRESENTATION_DISABLED;
   if(renderer && SDL_GetRenderLogicalPresentation(renderer,&w,&h,&mode) &&
      mode != SDL_LOGICAL_PRESENTATION_DISABLED) {
     if(!SDL_ConvertEventToRenderCoordinates(renderer,&e)) return 0;
   }
 }
 SDL_zero(*out);
 out->time=e.common.timestamp;
 switch(e.type) {
 case SDL_EVENT_QUIT: out->kind=1; break;
 case SDL_EVENT_WINDOW_CLOSE_REQUESTED: out->kind=2; out->window=e.window.windowID; break;
 case SDL_EVENT_WINDOW_RESIZED: case SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED:
   out->kind=3; out->window=e.window.windowID; out->x=e.window.data1; out->y=e.window.data2; break;
 case SDL_EVENT_WINDOW_FOCUS_GAINED: out->kind=4; out->window=e.window.windowID; break;
 case SDL_EVENT_WINDOW_FOCUS_LOST: out->kind=5; out->window=e.window.windowID; break;
 case SDL_EVENT_KEY_DOWN: case SDL_EVENT_KEY_UP:
   out->kind=e.type==SDL_EVENT_KEY_DOWN?6:7; out->window=e.key.windowID;
   out->code=e.key.scancode; out->value=e.key.key; out->repeat=e.key.repeat; break;
 case SDL_EVENT_MOUSE_MOTION:
   out->kind=8; out->window=e.motion.windowID; out->x=e.motion.x; out->y=e.motion.y;
   out->dx=e.motion.xrel; out->dy=e.motion.yrel; break;
 case SDL_EVENT_MOUSE_BUTTON_DOWN: case SDL_EVENT_MOUSE_BUTTON_UP:
   out->kind=e.type==SDL_EVENT_MOUSE_BUTTON_DOWN?9:10; out->window=e.button.windowID;
   out->code=e.button.button; out->value=e.button.clicks; out->x=e.button.x; out->y=e.button.y; break;
 case SDL_EVENT_MOUSE_WHEEL:
   out->kind=11; out->window=e.wheel.windowID;
   out->dx=e.wheel.x*(e.wheel.direction==SDL_MOUSEWHEEL_FLIPPED?-1:1);
   out->dy=e.wheel.y*(e.wheel.direction==SDL_MOUSEWHEEL_FLIPPED?-1:1); break;
 case SDL_EVENT_TEXT_INPUT: out->kind=12; out->window=e.text.windowID; out->text=e.text.text; break;
 case SDL_EVENT_GAMEPAD_ADDED: case SDL_EVENT_GAMEPAD_REMOVED:
   out->kind=e.type==SDL_EVENT_GAMEPAD_ADDED?13:14; out->device=e.gdevice.which; break;
 case SDL_EVENT_GAMEPAD_AXIS_MOTION:
   out->kind=15; out->device=e.gaxis.which; out->code=e.gaxis.axis; out->value=e.gaxis.value; break;
 case SDL_EVENT_GAMEPAD_BUTTON_DOWN: case SDL_EVENT_GAMEPAD_BUTTON_UP:
   out->kind=e.type==SDL_EVENT_GAMEPAD_BUTTON_DOWN?16:17; out->device=e.gbutton.which;
   out->code=e.gbutton.button; break;
 default:
   if(e.type>=SDL_EVENT_USER && e.type<SDL_EVENT_LAST) {
     out->kind=18; out->code=e.user.code; out->value=e.type; out->window=e.user.windowID;
   }
 }
 return 1;
}
static inline uint32_t fig_register(void) { return SDL_RegisterEvents(1); }
static inline bool fig_post(uint32_t type,int code,uint32_t window) {
 SDL_Event e; SDL_zero(e); e.type=type; e.user.code=code; e.user.windowID=window; return SDL_PushEvent(&e);
}
static inline bool fig_test_key(int code,int down) {
 SDL_Event e; SDL_zero(e); e.type=down?SDL_EVENT_KEY_DOWN:SDL_EVENT_KEY_UP;
 e.key.scancode=(SDL_Scancode)code; e.key.down=down!=0; return SDL_PushEvent(&e);
}
static inline uint32_t *fig_gamepads(int *n) { return SDL_GetGamepads(n); }
static inline void fig_free(void *p) { SDL_free(p); }
static inline void *fig_pad(uint32_t id) { return SDL_OpenGamepad(id); }
static inline void fig_pad_close(void *p) { SDL_CloseGamepad(p); }

static inline bool fig_render_rect(void *r,FigRect a) {
 SDL_FRect b={a.x,a.y,a.w,a.h}; return SDL_RenderFillRect(r,&b);
}
static inline bool fig_line(void *r,FigPoint a,FigPoint b) {
 return SDL_RenderLine(r,a.x,a.y,b.x,b.y);
}
static inline bool fig_rects(void *r,const FigRect *a,int n) {
 /* Convert in bounded batches without allocating per rectangle. */
 SDL_FRect b[256];
 for(int i=0;i<n;) {
   int k=n-i<256?n-i:256;
   for(int j=0;j<k;j++) { b[j].x=a[i+j].x; b[j].y=a[i+j].y; b[j].w=a[i+j].w; b[j].h=a[i+j].h; }
   if(!SDL_RenderFillRects(r,b,k)) return false; i+=k;
 }
 return true;
}

static inline int fig_pad_axis(void *p,int axis) { return SDL_GetGamepadAxis(p,(SDL_GamepadAxis)axis); }
static inline bool fig_pad_button(void *p,int button) { return SDL_GetGamepadButton(p,(SDL_GamepadButton)button); }

static inline void *fig_capture(void *r) {
 SDL_Surface *s=SDL_RenderReadPixels(r,NULL);
 if(!s) return NULL;
 SDL_Surface *out=SDL_ConvertSurface(s,SDL_PIXELFORMAT_RGBA32);
 SDL_DestroySurface(s);
 return out;
}
#endif
