# Performance

Run scripts/benchmark.sh from the repository root. The suite defaults to SDL dummy video and audio. Set SDL_VIDEODRIVER explicitly to test another available driver. The suite requests VSync off and includes presentation in renderer workloads. Results describe the selected renderer and machine, and do not measure GPU throughput or physical display latency.

Recorded results are in benchmarks/linux-dummy.csv and benchmarks/linux-memory.csv. The suite warms each workload once and reports the median of three runs. The rectangle and sprite workloads render 4×4 filled rectangles at precomputed positions in a 640×480 window. Texture blits use a shared 4×4 texture. Collision tests check one preselected overlapping pair per object. Pixel writes use a locked 256×256 surface. Event tests post and consume custom events. The batch variant queues up to 256 before polling. Resource tests create and close surfaces or textures.

Memory measurements use separate headless processes and Linux VmRSS before and after creating a sprite group. RSS includes allocator and process overhead, and varies with the OS.

On the tested Ryzen 7 8700F, 100,000 objects took about 10.76 ms for individual rectangles and 5.04 ms for batched rectangles. Sprite rendering took 12.27 ms and texture blits 8.29 ms. Event round trips took 97.25 ms versus 5.24 ms for batched posting and polling. This measurement suggests avoiding repeated empty-queue polls when processing large synthetic event batches. Ordinary input volumes are much smaller.

## Pygame comparison

benchmarks/cpu_rects.nim and benchmarks/pygame_rects.py compare CPU-only filled rectangles on 640×480 32-bit surfaces. Both clear the surface and draw the same precomputed rectangles. Neither presents a window. Results use one warmup and the median of five runs. Pygame 2.6.1 was installed in an isolated environment for this comparison only.

At 100,000 rectangles, Fig measured 2.623 ms and Pygame 31.187 ms. These results apply only to this workload, build and machine. Different SDL versions and pixel layouts may affect results. Run the Python script with an environment containing pygame to reproduce it.

Prefer batched rectangles for large uniform workloads, cached textures for repeated images, and a spatial index when collision candidates would otherwise grow quadratically.
