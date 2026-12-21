/* Test-only macOS event interposition for terminating documentation examples. */
#include <SDL3/SDL.h>
#include <dlfcn.h>
#include <stdlib.h>

static bool smoke_poll(SDL_Event *event) {
  static int empty;
  bool found = SDL_PollEvent(event);
  if (!found && event && ++empty >= 3) {
    SDL_zero(*event);
    event->type = SDL_EVENT_QUIT;
    empty = 0;
    return true;
  }
  return found;
}
__attribute__((used)) static struct {
  const void *replacement;
  const void *original;
} interpose[] __attribute__((section("__DATA,__interpose"))) = {
  {(const void *)smoke_poll, (const void *)SDL_PollEvent}
};
