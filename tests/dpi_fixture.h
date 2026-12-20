/* generate window-space events from known render-space positions */
#include <SDL3/SDL.h>
static bool dpi_motion(SDL_Renderer *r, SDL_Window *w, float x, float y) {
  float wx, wy;
  if (!SDL_RenderCoordinatesToWindow(r,x,y,&wx,&wy)) return false;
  SDL_Event e;
  SDL_zero(e);
  e.type = SDL_EVENT_MOUSE_MOTION;
  e.motion.windowID = SDL_GetWindowID(w);
  e.motion.x = wx;
  e.motion.y = wy;
  return SDL_PushEvent(&e);
}
static bool dpi_button(SDL_Renderer *r, SDL_Window *w, float x, float y) {
  float wx, wy;
  if (!SDL_RenderCoordinatesToWindow(r,x,y,&wx,&wy)) return false;
  SDL_Event e;
  SDL_zero(e);
  e.type = SDL_EVENT_MOUSE_BUTTON_DOWN;
  e.button.windowID = SDL_GetWindowID(w);
  e.button.button = SDL_BUTTON_LEFT;
  e.button.x = wx;
  e.button.y = wy;
  return SDL_PushEvent(&e);
}
static void dpi_software(void) {
  SDL_SetHint(SDL_HINT_RENDER_DRIVER, "software");
}
static void dpi_reset(void) {
  SDL_ResetHint(SDL_HINT_RENDER_DRIVER);
}
