"""Run one Pygame example with a synthetic close event after three polls."""
import runpy, sys, pygame
original = pygame.event.get
polls = 0
def get(*args, **kwargs):
    global polls
    events = original(*args, **kwargs)
    polls += 1
    if polls == 3: events.append(pygame.event.Event(pygame.QUIT))
    return events
pygame.event.get = get
runpy.run_path(sys.argv[1], run_name="__main__")
