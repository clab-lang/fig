import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('sound')
clock = pygame.time.Clock()
sound = pygame.mixer.Sound("examples/simple/assets/tone.wav")
sound.set_volume(0.3)
played = False
try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
        if not played:
            sound.play()
            played = True
        pygame.display.flip()
finally:
    pygame.quit()
