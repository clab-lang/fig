"""CPU-only comparison with cpu_rects.nim. Requires Pygame for this benchmark only."""
import os
os.environ["PYGAME_HIDE_SUPPORT_PROMPT"] = "1"
import statistics
import time
import pygame

surface = pygame.Surface((640, 480), flags=pygame.SRCALPHA, depth=32)
print("implementation,objects,median_ms,checksum")
for n in (100, 1000, 10000, 100000):
    positions = [(((i // 2) * 17) % 634 + i % 2, ((i // 2) * 31) % 476, 4, 4)
                 for i in range(n)]
    samples = []
    for run in range(-1, 5):
        start = time.perf_counter_ns()
        surface.fill((0, 0, 0, 255))
        for r in positions:
            pygame.draw.rect(surface, (0, 255, 0, 255), r)
        elapsed = (time.perf_counter_ns() - start) / 1e6
        if run >= 0:
            samples.append(elapsed)
    print(f"pygame,{n},{statistics.median(samples):.6f},{surface.get_at((0, 0)).g}")
