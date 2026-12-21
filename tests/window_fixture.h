#include <SDL3/SDL.h>
#ifdef _WIN32
#include <windows.h>
#endif
static bool fig_test_sync(void *w) { return SDL_SyncWindow((SDL_Window*)w); }
static bool fig_test_fullscreen(void *w) {
  return (SDL_GetWindowFlags((SDL_Window*)w) & SDL_WINDOW_FULLSCREEN) != 0;
}
#ifdef _WIN32
static unsigned fig_test_dpi(void *w) {
  HWND hwnd = (HWND)SDL_GetPointerProperty(SDL_GetWindowProperties((SDL_Window*)w),
    SDL_PROP_WINDOW_WIN32_HWND_POINTER, NULL);
  return hwnd ? GetDpiForWindow(hwnd) : 0;
}
#endif
