import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('image')
clock = pygame.time.Clock()
image = pygame.image.load("examples/simple/assets/checker.png").convert_alpha()
image = pygame.transform.scale(image,(96,96))
try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
        screen.blit(image,(100,100))
        pygame.display.flip()
finally:
    pygame.quit()
