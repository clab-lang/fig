/* pass image data between file codecs and sdl surfaces */
#include <SDL3/SDL.h>
#define STB_IMAGE_IMPLEMENTATION
#define STBI_NO_HDR
#define STBI_NO_LINEAR
#include "vendor/stb_image.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "vendor/stb_image_write.h"

void *fig_load_image(const char *path) {
 int w,h,n;
 unsigned char *p=stbi_load(path,&w,&h,&n,4);
 if(!p) { SDL_SetError("Image load %s: %s",path,stbi_failure_reason()); return NULL; }
 SDL_Surface *s=SDL_CreateSurface(w,h,SDL_PIXELFORMAT_RGBA32);
 if(s) for(int y=0;y<h;y++) SDL_memcpy((Uint8*)s->pixels+y*s->pitch,p+(size_t)y*w*4,(size_t)w*4);
 stbi_image_free(p);
 return s;
}
bool fig_save_image(void *p,const char *path,int format,int quality) {
 SDL_Surface *s=SDL_ConvertSurface(p,SDL_PIXELFORMAT_RGBA32);
 if(!s) return false;
 int ok=0;
 if(SDL_LockSurface(s)) {
   switch(format) {
     case 0: ok=stbi_write_png(path,s->w,s->h,4,s->pixels,s->pitch); break;
     case 1: ok=stbi_write_jpg(path,s->w,s->h,4,s->pixels,quality); break;
     case 2: ok=stbi_write_bmp(path,s->w,s->h,4,s->pixels); break;
   }
   SDL_UnlockSurface(s);
 }
 SDL_DestroySurface(s);
 if(!ok) SDL_SetError("Could not write image %s",path);
 return ok!=0;
}
