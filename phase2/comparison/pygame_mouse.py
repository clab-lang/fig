import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('mouse')
clock = pygame.time.Clock()
try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
        pygame.draw.circle(screen, 'blue', pygame.mouse.get_pos(), 16)
        pygame.display.flip()
finally:
    pygame.quit()
