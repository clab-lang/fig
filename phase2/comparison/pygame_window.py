import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('window')
clock = pygame.time.Clock()
try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
        pygame.display.flip()
finally:
    pygame.quit()
