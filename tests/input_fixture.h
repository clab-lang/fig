#include <SDL3/SDL.h>
static inline bool fixture_key(int key,bool down,bool repeat) {
 SDL_Event e; SDL_zero(e);
 e.type=down?SDL_EVENT_KEY_DOWN:SDL_EVENT_KEY_UP;
 e.key.scancode=(SDL_Scancode)key; e.key.down=down; e.key.repeat=repeat;
 return SDL_PushEvent(&e);
}
static inline bool fixture_button(int button,bool down) {
 SDL_Event e; SDL_zero(e);
 e.type=down?SDL_EVENT_MOUSE_BUTTON_DOWN:SDL_EVENT_MOUSE_BUTTON_UP;
 e.button.button=button; e.button.down=down; e.button.x=12; e.button.y=34;
 return SDL_PushEvent(&e);
}
static inline bool fixture_focus(void) {
 SDL_Event e; SDL_zero(e); e.type=SDL_EVENT_WINDOW_FOCUS_LOST; return SDL_PushEvent(&e);
}
