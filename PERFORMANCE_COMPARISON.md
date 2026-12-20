# Phase II performance comparison

Release ORC builds on Linux, Ryzen 7 8700F, SDL 3.4.22, Nim 2.4.2 and GCC 16.2.1. SDL offscreen OpenGL used the AMD Radeon RX 580. The desktop and background processes were active. Headless runs do not create a renderer.

Each layer ran in five alternating-order processes. The table reports the median of per-process mean frame times after 30 warmup frames. Graphical cases use 120 measured frames and glFinish after presentation. Headless uses 3,000 batches of 1,000 updates. Timing includes event polling and the managed frame lifecycle. Startup is measured from the benchmark's boot timestamp through the first completed frame, including lazy assets. RSS is peak process memory across the five runs, in KiB.

| Workload | N | Core ms | Simple ms | Overhead | Simple frames/s | Core / Simple startup ms | Core / Simple peak KiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| empty | 1 | 0.00716 | 0.00737 | +3.0% | 135650 | 123.7 / 119.8 | 71428 / 71572 |
| rect | 1000 | 0.56853 | 0.58247 | +2.5% | 1717 | 127.1 / 125.5 | 80044 / 80212 |
| circle | 100 | 0.49943 | 0.50256 | +0.6% | 1990 | 125.6 / 129.1 | 80372 / 80404 |
| batch | 1000 | 0.50589 | 0.50481 | -0.2% | 1981 | 125.3 / 131.6 | 80412 / 80124 |
| texture | 100 | 0.16149 | 0.16537 | +2.4% | 6047 | 132.7 / 129.8 | 81168 / 81024 |
| input | 1000 | 0.05752 | 0.05893 | +2.5% | 16969 | 126.7 / 129.2 | 71284 / 71476 |
| fixed | 1000 | 0.05289 | 0.05469 | +3.4% | 18284 | 124.4 / 123.7 | 71420 / 71700 |
| headless | 1000 | 0.00385 | 0.00381 | -1.2% | 262439 | 100.8 / 101.8 | 13596 / 13596 |
| text | 50 | 0.10464 | 0.10672 | +2.0% | 9370 | 132.5 / 128.9 | 83708 / 83980 |
| cache | 1000 | 0.01840 | 0.01893 | +2.9% | 52835 | 119.4 / 127.9 | 72704 / 72536 |
| load | 1 | 0.06600 | 0.06637 | +0.6% | 15067 | 129.4 / 121.2 | 72520 / 72496 |

## Allocation diagnostics

One separate run per layer used Nim `-d:useMalloc` and a glibc malloc/calloc/realloc interposer. Counts and requested bytes cover the measured interval across the process. They include SDL and driver CPU allocations, exclude GPU memory and allocations bypassing those functions, and are not used for timing. Requested bytes are cumulative, not live memory.

| Workload | Core / Simple calls | Core / Simple requested bytes | Core / Simple run range ms |
| --- | ---: | ---: | ---: |
| empty | 240 / 240 | 9600 / 9600 | 0.0067–0.0072 / 0.0068–0.0083 |
| rect | 668 / 668 | 40352 / 40352 | 0.5664–0.5705 / 0.5755–0.5878 |
| circle | 660 / 660 | 38880 / 38880 | 0.4986–0.5008 / 0.5002–0.5529 |
| batch | 2108 / 2108 | 8680352 / 8680352 | 0.5032–0.5075 / 0.5026–0.5080 |
| texture | 614 / 614 | 30416 / 30416 | 0.1585–0.1668 / 0.1613–0.1657 |
| input | 240 / 240 | 9600 / 9600 | 0.0516–0.0595 / 0.0564–0.0638 |
| fixed | 600 / 600 | 27840 / 27840 | 0.0525–0.0542 / 0.0522–0.0568 |
| headless | 0 / 0 | 0 / 0 | 0.0038–0.0040 / 0.0038–0.0038 |
| text | 608 / 608 | 29312 / 29312 | 0.1034–0.1053 / 0.1065–0.1086 |
| cache | 240 / 240 | 9600 / 9600 | 0.0183–0.0188 / 0.0188–0.0230 |
| load | 8040 / 8160 | 3193680 / 3199440 | 0.0645–0.0704 / 0.0639–0.0700 |

## Interpretation

The median overhead target of 5% was met in these workloads. Small differences and overlapping run ranges do not establish a universal bound. GPU synchronization, driver scheduling and very short headless timings add noise. Headless throughput in agent updates/s is 1,000 times the batch rate.

Rectangles and circles use equivalent primitives, batches use the same core submission, and textures use the same image. Input uses synthetic key transitions. Fixed steps compare the two fixed-step clocks. Text compares a warm Simple cache with a pre-rendered Core texture. Cache compares a path lookup in each layer. Load decodes and uploads an image each time. The Core direct-handle alternative avoids a path lookup altogether.

The exploratory [before run](phase2/raw/bench-before.jsonl) exposed repeated font-key construction. Simple now uses structured font keys and one lookup per cache access. The exploratory cache baseline used a direct handle and the headless baseline performed an extra clock advance, so those earlier ratios are not directly comparable. The final raw samples are in [bench.jsonl](phase2/raw/bench.jsonl) and the summary is in [bench-summary.json](phase2/raw/bench-summary.json).

Reproduce with [Phase II instructions](phase2/README.md).
