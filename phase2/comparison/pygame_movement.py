import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('movement')
clock = pygame.time.Clock()
position = pygame.Vector2(320,240)
try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
        keys = pygame.key.get_pressed()
        v = pygame.Vector2(keys[pygame.K_d]-keys[pygame.K_a], keys[pygame.K_s]-keys[pygame.K_w])
        position += (v.normalize() if v.length_squared() else v) * 200 * dt
        pygame.draw.circle(screen, "green", position, 20)
        pygame.display.flip()
finally:
    pygame.quit()
