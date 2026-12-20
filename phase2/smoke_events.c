/* Linux test-only SDL event injector. Close sample windows after three empty polls. */
#define _GNU_SOURCE
#include <SDL3/SDL.h>
#include <dlfcn.h>
#include <stdlib.h>
bool SDL_PollEvent(SDL_Event *event) {
  static bool (*real_poll)(SDL_Event *);
  static int empty_polls;
  if (!real_poll) real_poll = dlsym(RTLD_NEXT, "SDL_PollEvent");
  bool found = real_poll(event);
  if (!found && event && getenv("FIG_SMOKE_FRAMES") &&
      ++empty_polls >= atoi(getenv("FIG_SMOKE_FRAMES"))) {
    SDL_zero(*event);
    event->type = SDL_EVENT_QUIT;
    empty_polls = 0;
    return true;
  }
  return found;
}
