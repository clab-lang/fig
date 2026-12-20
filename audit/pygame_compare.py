import os
os.environ["PYGAME_HIDE_SUPPORT_PROMPT"]="1"
import json,sys,time,resource
import pygame
mode,n=sys.argv[1],int(sys.argv[2])
def mem():
    with open("/proc/self/status") as f:
        return int(next(x.split()[1] for x in f if x.startswith("VmRSS:")))
def peak(): return resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
before=mem()
pygame.display.init()
pygame.joystick.init()
if mode!="window": pygame.display.quit()
rects=[]; points=[]; velocities=[]
for i in range(n):
    x=((i//2)*17)%1272+i%2
    y=((i//2)*31)%712
    rects.append(pygame.Rect(x,y,4,4))
    points.append(pygame.Vector2(x,y))
    velocities.append(pygame.Vector2(i%5-2,i%7-3))
surface=tile=None
if mode in ("rect","circle","sprite","pixels"):
    surface=pygame.Surface((1280,720),pygame.SRCALPHA,32)
    tile=pygame.Surface((4,4),pygame.SRCALPHA,32)
    tile.fill((0,255,0,255))
group=None
if mode=="memory":
    group=pygame.sprite.Group()
    for i in range(n):
        s=pygame.sprite.Sprite(group)
        s.rect=rects[i].copy()
        s.velocity=velocities[i].copy()
allocated=mem()
checksum=0.0
def frame():
    global checksum
    if mode=="window":
        pygame.display.set_mode((1280,720),flags=pygame.HIDDEN)
        pygame.display.quit()
        pygame.display.init()
    elif mode=="rect":
        surface.fill((0,0,0,255))
        for r in rects: pygame.draw.rect(surface,(0,255,0,255),r)
    elif mode=="circle":
        surface.fill((0,0,0,255))
        for p in points: pygame.draw.circle(surface,(0,255,0,255),(int(p.x),int(p.y)),3)
    elif mode=="sprite":
        surface.fill((0,0,0,255))
        for r in rects: surface.blit(tile,r.topleft)
    elif mode=="pixels":
        surface.fill((0,0,0,255))
        for i in range(n): surface.set_at((i%1280,(i//1280)%720),(0,255,0,255))
    elif mode=="vector":
        checksum+=sum(points[i].dot(velocities[i]) for i in range(n))
    elif mode=="collision":
        checksum+=sum(rects[i].colliderect(rects[i^1]) for i in range(n))
    elif mode=="moving":
        for i in range(n):
            points[i]+=velocities[i]
            if points[i].x<0: points[i].x=1280
            if points[i].x>1280: points[i].x=0
            if points[i].y<0: points[i].y=720
            if points[i].y>720: points[i].y=0
        checksum+=sum((points[i]-points[i^1]).length_squared()<=16 for i in range(n))
    elif mode!="memory": raise ValueError(mode)
for _ in range(2): frame()
samples=[]
for _ in range(5):
    start=time.perf_counter_ns(); cpu=time.process_time_ns()
    for _ in range(3): frame()
    samples.append({"ms_per_frame":(time.perf_counter_ns()-start)/3e6,
                    "cpu_ms_per_frame":(time.process_time_ns()-cpu)/3e6})
print(json.dumps({"implementation":"pygame","mode":mode,"n":n,"samples":samples,
    "rss_before_kib":before,"rss_allocated_kib":allocated,"peak_kib":peak(),
    "checksum":checksum,"pygame":pygame.version.ver,"sdl":pygame.get_sdl_version(),
    "python":sys.version.split()[0]}))
pygame.quit()
