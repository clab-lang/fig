import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('fixed')
clock = pygame.time.Clock()
accumulator = 0.0
position = pygame.Vector2(20,200)
try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
        accumulator += dt
        steps = min(int(accumulator/(1/60)),8)
        accumulator -= steps/60
        for step in range(steps):
            position.x += 100/60
            if position.x >= 640: position.x = 0
        pygame.draw.circle(screen,"green",position,12)
        pygame.display.flip()
finally:
    pygame.quit()
