# Phase IV performance

Linux x86-64, release ORC, Nim 2.4.2, SDL 3.4.22. The original Phase II harness uses offscreen OpenGL on the RX 580 and waits for completed draws. Each layer ran in five alternating-order processes after warmup. Each process measured 120 frames or 3,000 headless batches. Entries are medians of process means in milliseconds. The final column shows the full range of Simple process means.

The first run exceeded 5% in four cases. I separated loading from the frequent image cache hit and inlined simulation clock forwarding. All cases were repeated. Input uses the same underlying event routines and its timing varied without a targeted change. The rerun estimates typical costs on this host. It cannot isolate the effect of those changes from timing noise.

| Workload | Initial overhead | Core | Simple | Final overhead | Simple range |
|---|---:|---:|---:|---:|---:|
| empty | +0.85% | 0.007263 | 0.007487 | +3.07% | 0.006789–0.008791 |
| rect | +3.27% | 0.565989 | 0.583790 | +3.15% | 0.578538–0.586353 |
| circle | +0.72% | 0.498834 | 0.502517 | +0.74% | 0.501630–0.507169 |
| batch | -0.10% | 0.503177 | 0.502873 | -0.06% | 0.500075–0.511082 |
| texture | +3.18% | 0.160895 | 0.164635 | +2.32% | 0.164210–0.165961 |
| input | +5.59% | 0.056124 | 0.058422 | +4.09% | 0.057385–0.070898 |
| fixed | +7.51% | 0.051935 | 0.053271 | +2.57% | 0.051991–0.054807 |
| headless | +0.57% | 0.000841 | 0.000841 | +0.04% | 0.000838–0.000860 |
| text | +2.42% | 0.106878 | 0.107980 | +1.03% | 0.107341–0.110063 |
| cache | +7.93% | 0.019696 | 0.020673 | +4.96% | 0.020272–0.023129 |
| load | +6.85% | 0.066640 | 0.067497 | +1.29% | 0.064648–0.069871 |

## Simple across versions

This separate run alternates the Phase II commit 781ac03 and current Simple. Phase III is historical. Compare the paired columns first. The Phase II Simple versus Core maximum was about 3.4%. The current maximum is close to the 5% target and individual samples can exceed it.

| Mode | II rebuilt | III saved | IV | IV vs II | IV vs III |
|---|---:|---:|---:|---:|---:|
| empty | 0.007434 | 0.006305 | 0.006918 | -6.95% | +9.72% |
| rect | 0.584978 | 0.581180 | 0.584382 | -0.10% | +0.55% |
| circle | 0.501374 | 0.501451 | 0.502576 | +0.24% | +0.22% |
| batch | 0.501359 | 0.502719 | 0.501185 | -0.03% | -0.31% |
| texture | 0.163323 | 0.162920 | 0.163729 | +0.25% | +0.50% |
| input | 0.056092 | 0.055598 | 0.056629 | +0.96% | +1.86% |
| fixed | 0.054043 | 0.051974 | 0.052122 | -3.55% | +0.28% |
| headless | 0.003819 | 0.000838 | 0.000841 | -77.99% | +0.27% |
| text | 0.108345 | 0.106654 | 0.106279 | -1.91% | -0.35% |
| cache | 0.019980 | 0.020923 | 0.020231 | +1.25% | -3.31% |
| load | 0.069101 | 0.062833 | 0.065756 | -4.84% | +4.65% |

Separate glibc diagnostics matched allocation calls and requested bytes in 11/11 cases. These counts include SDL. Across graphical processes the medians were
- before — startup 111.95 ms, peak RSS 76,086 KiB
- after — startup 112.45 ms, peak RSS 76,074 KiB

## UI and spatial searches

The old caption lookup built two identical strings with decimal color channels. The revised key pairs the message with four packed bytes. The widget benchmark reuses labels and draws overlapping controls without presentation. Each median represents three processes of five frames. Small changes are sensitive to font setup and system load.

| Widgets / graph samples | III ms | IV before ms | IV after ms | Change within IV |
|---|---:|---:|---:|---:|
| 10 widgets | 0.1588 | 0.1539 | 0.1568 | +1.88% |
| 100 widgets | 0.4791 | 0.4868 | 0.4622 | -5.07% |
| 1,000 widgets | 3.8932 | 3.8958 | 3.7871 | -2.79% |
| 10,000 widgets | 37.1733 | 37.2848 | 36.4900 | -2.13% |
| 1,000 graph samples | 0.1768 | 0.1783 | 0.1696 | -4.85% |
| 100,000 graph samples | 0.4355 | 0.4513 | 0.4556 | +0.97% |
| 1,000,000 graph samples | 2.7802 | 2.7944 | 2.8715 | +2.76% |

With 10,000 uniform sprites in 64-pixel cells, median query time was 0.267 µs versus 0.264 µs in Phase I. Median rebuild took 0.534 ms. Each run checked 200 queries against a full scan.

With 10,000 clustered sprites in 64-pixel cells, median query time was 2.081 µs versus 2.193 µs in Phase I. Median rebuild took 0.356 ms. Each run checked 200 queries against a full scan.

## Compute and effects

Vulkan on the RX 9060. Three processes per size with 20 ReLU iterations. Persistent work includes submission and completion waits. Full transfers include upload and readback. All times are milliseconds.

| Elements | CPU | III persistent | IV persistent | IV with transfers | Init | Pipeline | Upload | Download | Peak KiB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1,000 | 0.00082 | 0.04412 | 0.04424 | 0.21959 | 23.19197 | 0.11551 | 0.42581 | 0.09037 | 47,348 |
| 10,000 | 0.00801 | 0.04493 | 0.04686 | 0.22189 | 23.38442 | 0.10860 | 0.42043 | 0.12896 | 47,200 |
| 100,000 | 0.07982 | 0.04500 | 0.04577 | 0.55608 | 23.85555 | 0.10749 | 0.49481 | 0.49943 | 48,416 |
| 1,000,000 | 0.56822 | 0.06954 | 0.06634 | 4.40831 | 23.03436 | 0.10811 | 1.30644 | 3.89826 | 62,852 |

Upload and download can dominate a small operation. Keep data on the device between passes. The device startup samples include a cold outlier. Shader figures below are completed milliseconds per pass, median of three process means. SDL does not provide portable device memory or timestamp data here.

| Effect | 320×240 | 800×600 | 1920×1080 | 1080p vs III |
|---|---:|---:|---:|---:|
| identity | 0.0472 | 0.0557 | 0.0801 | +0.64% |
| grayscale | 0.0458 | 0.0565 | 0.0792 | -0.73% |
| tint | 0.0454 | 0.0542 | 0.0795 | +1.11% |
| pixelate | 0.0459 | 0.0525 | 0.0763 | +1.31% |
| wave | 0.0458 | 0.0520 | 0.0791 | +1.60% |
| blur | 0.0496 | 0.0705 | 0.1530 | +3.31% |
| glow | 0.0489 | 0.0710 | 0.1555 | +6.41% |
| vignette | 0.0457 | 0.0561 | 0.0830 | +0.10% |
| noise | 0.0464 | 0.0550 | 0.0857 | -1.07% |

See [raw results](phase4/raw/) and [reproduction](phase4/README.md).
