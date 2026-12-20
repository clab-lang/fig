import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('thousand')
clock = pygame.time.Clock()
elapsed = 0.0
try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
        elapsed += dt
        for i in range(1000):
            pygame.draw.rect(screen,"green",((i*37+int(elapsed*60))%636,(i*71)%476,4,4))
        pygame.display.flip()
finally:
    pygame.quit()
