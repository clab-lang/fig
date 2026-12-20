import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('camera')
clock = pygame.time.Clock()
camera = pygame.Vector2()
zoom = 1.0
font = pygame.font.Font("src/fig/assets/NotoSans-Regular.ttf",20)
try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
        keys = pygame.key.get_pressed()
        v = pygame.Vector2(keys[pygame.K_RIGHT]-keys[pygame.K_LEFT],keys[pygame.K_DOWN]-keys[pygame.K_UP])
        camera += (v.normalize() if v.length_squared() else v)*150*dt
        if keys[pygame.K_q]: zoom = max(0.25,zoom-dt)
        if keys[pygame.K_e]: zoom = min(4,zoom+dt)
        p = (pygame.Vector2(200,150)-camera)*zoom
        pygame.draw.rect(screen,"blue",(*p,100*zoom,80*zoom))
        screen.blit(font.render("Arrows pan, Q/E zoom",True,"white"),(12,12))
        pygame.display.flip()
finally:
    pygame.quit()
