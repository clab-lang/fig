"""Generate standalone pre-Phase-II Fig and Pygame equivalents for the 12 examples."""
from pathlib import Path
out = Path(__file__).resolve().parent / "comparison"
out.mkdir(exist_ok=True)
# setup, per-frame, cleanup. These use only the original Fig API.
core = {
"window": ("", "", ""),
"shape": ("", "draw.circle(w, Red, vec2(320,240), 40, true)", ""),
"movement": ("var position = vec2(320,240)", """let dx = ord(input.held(keyD))-ord(input.held(keyA))
let dy = ord(input.held(keyS))-ord(input.held(keyW))
position = position + vec2(dx,dy).normalized * (200 * dt)
draw.circle(w, Green, position, 20, true)""", ""),
"mouse": ("", "draw.circle(w, Blue, input.mouse, 16, true)", ""),
"image": ("""let surface = loadImage("examples/simple/assets/checker.png")
let texture = w.newTexture(surface)
surface.close()""", "texture.blit(100,100,96,96)", "texture.close()"),
"sound": ("""let sound = loadSound("examples/simple/assets/tone.wav")
var voice: Voice
var played = false""", """if not played:
  voice = sound.play(volume=0.3)
  played = true""", """if voice != nil: voice.close()
sound.close()"""),
"text": ("""let font = loadFont("src/fig/assets/NotoSans-Regular.ttf",20)""",
         'w.drawText(font,"Hello, Fig!",White,320,220,center)', "font.close()"),
"thousand": ("""var elapsed = 0.0
var boxes = newSeq[Rect](1000)""", """elapsed += dt
for i in 0..<boxes.len:
  boxes[i] = rect((i*37+(elapsed*60).int) mod 636,(i*71) mod 476,4,4)
rectangles(w,Green,boxes)""", ""),
"collision": ("""var position = vec2(40,200)
let obstacle = rect(300,200,60,60)""", """let dx = ord(input.held(keyRight))-ord(input.held(keyLeft))
let dy = ord(input.held(keyDownArrow))-ord(input.held(keyUpArrow))
position = position + vec2(dx,dy).normalized * (180 * dt)
let player = rect(position.x.int,position.y.int,30,30)
draw.rectangle(w,Blue,obstacle,true)
draw.rectangle(w,(if overlaps(player,obstacle): Red else: Green),player,true)""", ""),
"camera": ("""var cameraPosition = vec2(0,0)
var zoom = 1.0'f32
let font = loadFont("src/fig/assets/NotoSans-Regular.ttf",20)""", """let dx = ord(input.held(keyRight))-ord(input.held(keyLeft))
let dy = ord(input.held(keyDownArrow))-ord(input.held(keyUpArrow))
cameraPosition = cameraPosition + vec2(dx,dy).normalized * (150 * dt)
if input.held(keyQ): zoom = max(0.25'f32,zoom-dt.float32)
if input.held(keyE): zoom = min(4'f32,zoom+dt.float32)
let p = (vec2(200,150)-cameraPosition)*zoom
draw.rectangle(w,Blue,rect(p.x.round.int,p.y.round.int,
  (100*zoom).round.int,(80*zoom).round.int),true)
w.drawText(font,"Arrows pan, Q/E zoom",White,12,12)""", "font.close()"),
"fixed": ("""var simulation = initFixedStep(60)
var position = vec2(20,200)""", """for step in 0..<simulation.advance(dt):
  position.x += 100 * simulation.step.float32
  if position.x >= 640: position.x = 0
draw.circle(w,Green,position,12,true)""", ""),
}
def indent(s, n):
    return "\n".join(" "*n+line if line else "" for line in s.splitlines())
for name,(setup,frame,cleanup) in core.items():
    text = ("import std/math\n" if name == "camera" else "") + """import fig

initialize()
let w = setMode(640,480,""" + '"'+name+'"' + """)
""" + (setup+"\n" if setup else "") + """try:
  var input: Input
  var event: Event
  var clock = initClock(60)
  while not input.quitRequested:
    let dt = clock.tick()
    input.beginFrame()
    while pollEvent(event): input.update(event)
    w.fill(Black)
""" + (indent(frame,4)+"\n" if frame else "") + """    w.flip()
finally:
""" + (indent(cleanup,2)+"\n" if cleanup else "") + """  w.close()
  shutdown()
"""
    (out/("core_"+name+".nim")).write_text(text)
(out/"core_headless.nim").write_text("""import fig

initialize(headless=true)
try:
  var distance = 0.0
  let step = initFixedStep(60)
  for tick in 0..<10000:
    distance += 10 * step.step
  echo "Distance after 10,000 ticks: ", distance
finally:
  shutdown()
""")
pygame = {
"window": ("", "", ""),
"shape": ("", "pygame.draw.circle(screen, 'red', (320,240), 40)", ""),
"movement": ("position = pygame.Vector2(320,240)", """keys = pygame.key.get_pressed()
v = pygame.Vector2(keys[pygame.K_d]-keys[pygame.K_a], keys[pygame.K_s]-keys[pygame.K_w])
position += (v.normalize() if v.length_squared() else v) * 200 * dt
pygame.draw.circle(screen, "green", position, 20)""", ""),
"mouse": ("", "pygame.draw.circle(screen, 'blue', pygame.mouse.get_pos(), 16)", ""),
"image": ('image = pygame.image.load("examples/simple/assets/checker.png").convert_alpha()\nimage = pygame.transform.scale(image,(96,96))', "screen.blit(image,(100,100))", ""),
"sound": ('sound = pygame.mixer.Sound("examples/simple/assets/tone.wav")\nsound.set_volume(0.3)\nplayed = False', """if not played:
    sound.play()
    played = True""", ""),
"text": ('font = pygame.font.Font("src/fig/assets/NotoSans-Regular.ttf",20)\nlabel = font.render("Hello, Fig!",True,"white")',
         "screen.blit(label,(320-label.get_width()/2,220))", ""),
"thousand": ("elapsed = 0.0", """elapsed += dt
for i in range(1000):
    pygame.draw.rect(screen,"green",((i*37+int(elapsed*60))%636,(i*71)%476,4,4))""", ""),
"collision": ("position = pygame.Vector2(40,200)\nobstacle = pygame.Rect(300,200,60,60)", """keys = pygame.key.get_pressed()
v = pygame.Vector2(keys[pygame.K_RIGHT]-keys[pygame.K_LEFT],keys[pygame.K_DOWN]-keys[pygame.K_UP])
position += (v.normalize() if v.length_squared() else v)*180*dt
player = pygame.Rect(position.x,position.y,30,30)
pygame.draw.rect(screen,"blue",obstacle)
pygame.draw.rect(screen,"red" if player.colliderect(obstacle) else "green",player)""", ""),
"camera": ('camera = pygame.Vector2()\nzoom = 1.0\nfont = pygame.font.Font("src/fig/assets/NotoSans-Regular.ttf",20)', """keys = pygame.key.get_pressed()
v = pygame.Vector2(keys[pygame.K_RIGHT]-keys[pygame.K_LEFT],keys[pygame.K_DOWN]-keys[pygame.K_UP])
camera += (v.normalize() if v.length_squared() else v)*150*dt
if keys[pygame.K_q]: zoom = max(0.25,zoom-dt)
if keys[pygame.K_e]: zoom = min(4,zoom+dt)
p = (pygame.Vector2(200,150)-camera)*zoom
pygame.draw.rect(screen,"blue",(*p,100*zoom,80*zoom))
screen.blit(font.render("Arrows pan, Q/E zoom",True,"white"),(12,12))""", ""),
"fixed": ("accumulator = 0.0\nposition = pygame.Vector2(20,200)", """accumulator += dt
steps = min(int(accumulator/(1/60)),8)
accumulator -= steps/60
for step in range(steps):
    position.x += 100/60
    if position.x >= 640: position.x = 0
pygame.draw.circle(screen,"green",position,12)""", ""),
}
for name,(setup,frame,cleanup) in pygame.items():
    text = """import pygame

pygame.init()
screen = pygame.display.set_mode((640,480))
pygame.display.set_caption('""" + name + """')
clock = pygame.time.Clock()
""" + (setup+"\n" if setup else "") + """try:
    running = True
    while running:
        dt = min(clock.tick(60)/1000, 0.1)
        for event in pygame.event.get():
            if event.type == pygame.QUIT: running = False
        screen.fill("black")
""" + (indent(frame,8)+"\n" if frame else "") + """        pygame.display.flip()
finally:
    pygame.quit()
"""
    (out/("pygame_"+name+".py")).write_text(text)
(out/"pygame_headless.py").write_text("""distance = 0.0
for tick in range(10000):
    distance += 10/60
print("Distance after 10,000 ticks:", distance)
""")
