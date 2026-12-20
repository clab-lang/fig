/* Synthetic SDL events for automated Fig Simple input tests. */
#include <SDL3/SDL.h>
static inline bool fig_test_motion(uint32_t window, float x, float y, float dx, float dy) {
 SDL_Event e; SDL_zero(e); e.type=SDL_EVENT_MOUSE_MOTION;
 e.motion.windowID=window; e.motion.x=x; e.motion.y=y; e.motion.xrel=dx; e.motion.yrel=dy;
 return SDL_PushEvent(&e);
}
static inline bool fig_test_button(uint32_t window, bool down) {
 SDL_Event e; SDL_zero(e); e.type=down?SDL_EVENT_MOUSE_BUTTON_DOWN:SDL_EVENT_MOUSE_BUTTON_UP;
 e.button.windowID=window; e.button.button=SDL_BUTTON_LEFT; e.button.down=down;
 e.button.x=12; e.button.y=20;
 return SDL_PushEvent(&e);
}
