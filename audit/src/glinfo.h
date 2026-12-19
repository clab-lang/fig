#include <SDL3/SDL.h>
static inline const char *audit_gl_string(unsigned int name) {
 typedef const unsigned char *(*GetString)(unsigned int);
 GetString f=(GetString)SDL_GL_GetProcAddress("glGetString");
 return f?(const char*)f(name):NULL;
}
static inline int audit_gl_finish(void) {
 typedef void (*Finish)(void);
 Finish f=(Finish)SDL_GL_GetProcAddress("glFinish");
 if(!f) return 0;
 f(); return 1;
}
static inline int audit_fullscreen(unsigned int id) {
 SDL_Window *w=SDL_GetWindowFromID(id);
 return w && (SDL_GetWindowFlags(w) & SDL_WINDOW_FULLSCREEN) != 0;
}
