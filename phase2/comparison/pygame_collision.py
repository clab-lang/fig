import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('collision')
clock = pygame.time.Clock()
position = pygame.Vector2(40,200)
obstacle = pygame.Rect(300,200,60,60)
try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
        keys = pygame.key.get_pressed()
        v = pygame.Vector2(keys[pygame.K_RIGHT]-keys[pygame.K_LEFT],keys[pygame.K_DOWN]-keys[pygame.K_UP])
        position += (v.normalize() if v.length_squared() else v)*180*dt
        player = pygame.Rect(position.x,position.y,30,30)
        pygame.draw.rect(screen,"blue",obstacle)
        pygame.draw.rect(screen,"red" if player.colliderect(obstacle) else "green",player)
        pygame.display.flip()
finally:
    pygame.quit()
