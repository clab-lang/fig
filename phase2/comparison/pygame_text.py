import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('text')
clock = pygame.time.Clock()
font = pygame.font.Font("src/fig/assets/NotoSans-Regular.ttf",20)
label = font.render("Hello, Fig!",True,"white")
try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
        screen.blit(label,(320-label.get_width()/2,220))
        pygame.display.flip()
finally:
    pygame.quit()
