# Benchmark measurements

Release build, Nim ORC, 1280x720. Unrestricted rendering uses SDL offscreen OpenGL on the RX 580. Each case has 2 warmup frames and 3 runs of 6 measured frames. Completed time includes glFinish after present. Submission is measured before glFinish and may include driver waits. FPS is the reciprocal of mean completed time. CPU is process CPU time divided by wall time and can exceed 100%. GPU busy is a 50 ms system-wide sysfs sample on card2, including startup and warmup. Short cases may have no samples. Peak is process RSS high-water, not VRAM.

## Rendering

| Workload | Objects | FPS | Median ms | P95 ms | P99 ms | Submit ms | CPU % | GPU % | Peak KiB |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| rect | 100 | 9220.8 | 0.107 | 0.118 | 0.121 | 0.012 | 20.924 | n/a | 80240 |
| rect | 1000 | 1770.8 | 0.557 | 0.596 | 0.604 | 0.076 | 16.573 | 0.000 | 80448 |
| rect | 5000 | 388.1 | 2.579 | 2.640 | 2.696 | 0.433 | 16.903 | 23.750 | 81352 |
| rect | 10000 | 193.0 | 5.170 | 5.316 | 5.572 | 0.910 | 18.046 | 38.200 | 82816 |
| rect | 25000 | 79.8 | 12.508 | 12.667 | 12.688 | 2.015 | 16.331 | 62.500 | 86452 |
| rect | 50000 | 39.9 | 24.989 | 25.629 | 26.032 | 4.124 | 16.809 | 62.357 | 93284 |
| rect | 100000 | 19.9 | 50.246 | 50.556 | 50.815 | 8.673 | 17.278 | 87.500 | 106288 |
| rect | 250000 | 8.0 | 125.018 | 125.920 | 126.060 | 21.452 | 17.117 | 75.000 | 146312 |
| circle | 100 | 2429.0 | 0.406 | 0.442 | 0.460 | 0.051 | 15.573 | 0.000 | 80428 |
| circle | 1000 | 290.2 | 3.443 | 3.524 | 3.570 | 0.472 | 14.149 | 24.750 | 81824 |
| circle | 5000 | 58.9 | 16.943 | 17.208 | 17.263 | 2.306 | 13.962 | 70.000 | 89672 |
| circle | 10000 | 29.7 | 33.727 | 33.869 | 33.913 | 4.589 | 13.570 | 58.588 | 97224 |
| circle | 25000 | 11.8 | 84.720 | 85.209 | 85.224 | 12.155 | 14.361 | 79.641 | 123828 |
| circle | 50000 | 5.8 | 170.986 | 171.558 | 171.605 | 26.034 | 15.195 | 81.773 | 165488 |
| circle | 100000 | 3.0 | 338.230 | 339.728 | 339.734 | 48.529 | 14.343 | 83.562 | 248720 |
| circle | 250000 | 1.2 | 859.919 | 860.758 | 861.497 | 135.850 | 15.753 | 82.571 | 498080 |
| line | 100 | 13560.9 | 0.074 | 0.080 | 0.082 | 0.010 | 28.863 | 0.000 | 80136 |
| line | 1000 | 5015.7 | 0.200 | 0.221 | 0.224 | 0.083 | 46.451 | 0.000 | 80472 |
| line | 5000 | 1413.6 | 0.694 | 0.780 | 0.809 | 0.338 | 51.451 | 0.000 | 80840 |
| line | 10000 | 741.7 | 1.320 | 1.490 | 1.498 | 0.664 | 53.014 | 3.000 | 81728 |
| line | 25000 | 304.9 | 3.349 | 3.398 | 3.447 | 1.842 | 54.193 | 0.750 | 84232 |
| line | 50000 | 154.1 | 6.506 | 6.668 | 6.781 | 3.516 | 54.116 | 22.667 | 88132 |
| line | 100000 | 78.0 | 12.836 | 13.010 | 13.023 | 6.916 | 54.022 | 51.333 | 95784 |
| line | 250000 | 31.8 | 31.363 | 31.746 | 31.914 | 16.823 | 53.671 | 31.176 | 119760 |
| textured | 100 | 6598.2 | 0.150 | 0.163 | 0.170 | 0.015 | 15.225 | 0.000 | 80348 |
| textured | 1000 | 1015.4 | 0.983 | 1.007 | 1.032 | 0.083 | 9.747 | 1.333 | 80352 |
| textured | 5000 | 213.1 | 4.686 | 4.764 | 4.766 | 0.422 | 9.474 | 30.800 | 82196 |
| textured | 10000 | 107.6 | 9.286 | 9.393 | 9.417 | 0.836 | 9.307 | 50.286 | 84532 |
| textured | 25000 | 43.4 | 23.022 | 23.195 | 23.403 | 2.079 | 9.253 | 66.846 | 91204 |
| textured | 50000 | 21.8 | 45.873 | 46.466 | 46.511 | 4.284 | 9.459 | 76.227 | 104208 |
| textured | 100000 | 10.8 | 92.879 | 93.490 | 93.678 | 9.918 | 10.800 | 83.095 | 128356 |
| textured | 250000 | 4.3 | 233.495 | 234.168 | 234.419 | 26.534 | 11.347 | 84.902 | 192724 |
| moving | 100 | 8802.1 | 0.109 | 0.137 | 0.152 | 0.013 | 23.030 | 0.000 | 80328 |
| moving | 1000 | 1717.1 | 0.583 | 0.602 | 0.608 | 0.102 | 18.697 | 0.000 | 80444 |
| moving | 5000 | 377.3 | 2.661 | 2.703 | 2.704 | 0.523 | 19.554 | 23.500 | 82076 |
| moving | 10000 | 189.1 | 5.287 | 5.351 | 5.513 | 1.059 | 20.267 | 39.000 | 83984 |
| moving | 25000 | 75.4 | 13.237 | 13.421 | 13.705 | 2.749 | 20.991 | 54.444 | 90252 |
| moving | 50000 | 38.7 | 25.817 | 25.998 | 26.133 | 4.945 | 19.309 | 55.571 | 100540 |
| moving | 100000 | 19.2 | 52.117 | 52.583 | 52.789 | 10.566 | 20.319 | 76.200 | 122828 |
| moving | 250000 | 7.6 | 131.933 | 132.790 | 132.875 | 28.374 | 21.538 | 73.102 | 182732 |
| mixed | 100 | 3783.9 | 0.262 | 0.278 | 0.284 | 0.032 | 25.290 | 0.000 | 80460 |
| mixed | 1000 | 544.6 | 1.818 | 1.898 | 2.008 | 0.228 | 15.506 | 15.500 | 80904 |
| mixed | 5000 | 129.6 | 7.742 | 7.783 | 7.791 | 1.942 | 17.497 | 49.167 | 83656 |
| mixed | 10000 | 67.0 | 14.905 | 15.071 | 15.118 | 4.518 | 17.858 | 55.222 | 87092 |
| mixed | 25000 | 27.7 | 36.135 | 36.306 | 36.403 | 11.841 | 17.506 | 72.111 | 98040 |
| mixed | 50000 | 14.0 | 71.532 | 71.963 | 72.080 | 24.161 | 17.349 | 81.758 | 115920 |
| mixed | 100000 | 7.0 | 142.576 | 144.403 | 150.209 | 89.205 | 17.839 | 82.905 | 149648 |
| mixed | 250000 | 2.8 | 354.771 | 355.561 | 355.805 | 301.720 | 17.282 | 85.111 | 254576 |
| batch | 100 | 10278.3 | 0.097 | 0.101 | 0.101 | 0.003 | 14.010 | 0.000 | 80124 |
| batch | 1000 | 1951.1 | 0.504 | 0.540 | 0.547 | 0.019 | 7.611 | 1.000 | 80300 |
| batch | 5000 | 446.7 | 2.237 | 2.266 | 2.272 | 0.090 | 4.765 | 22.750 | 80996 |
| batch | 10000 | 226.3 | 4.413 | 4.450 | 4.458 | 0.181 | 4.589 | 36.000 | 81876 |
| batch | 25000 | 91.4 | 10.919 | 11.013 | 11.081 | 0.466 | 4.566 | 55.250 | 84320 |
| batch | 50000 | 45.6 | 21.919 | 22.019 | 22.032 | 1.087 | 5.144 | 73.750 | 88696 |
| batch | 100000 | 22.5 | 44.286 | 44.607 | 44.618 | 2.729 | 6.367 | 81.591 | 97108 |
| batch | 250000 | 9.0 | 111.251 | 111.673 | 111.697 | 7.714 | 6.961 | 86.240 | 122904 |


## Spatial index

Build is first rebuild; rebuild is median of three after movement. Query latency includes result allocation. Brute time uses the same queries. Every query was checked for exact sprite identity.

| N | Distribution | Cell | Build ms | Rebuild ms | Query us | Q/s | Brute ms | Checked | Peak KiB |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 100 | uniform | 16 | 0.022 | 0.006 | 0.197 | 5070994 | 0.258 | 200 | 8828 |
| 100 | uniform | 64 | 0.020 | 0.005 | 0.087 | 11467890 | 0.257 | 200 | 8928 |
| 100 | uniform | 256 | 0.015 | 0.004 | 0.088 | 11337868 | 0.261 | 200 | 8764 |
| 100 | clustered | 16 | 0.021 | 0.006 | 0.174 | 5748778 | 0.255 | 200 | 8848 |
| 100 | clustered | 64 | 0.021 | 0.005 | 0.095 | 10559662 | 0.255 | 200 | 8852 |
| 100 | clustered | 256 | 0.021 | 0.005 | 0.093 | 10729614 | 0.252 | 200 | 8884 |
| 1000 | uniform | 16 | 0.185 | 0.065 | 0.184 | 5445140 | 2.632 | 200 | 9316 |
| 1000 | uniform | 64 | 0.118 | 0.052 | 0.113 | 8826125 | 2.634 | 200 | 9172 |
| 1000 | uniform | 256 | 0.069 | 0.051 | 0.196 | 5112474 | 2.796 | 200 | 8908 |
| 1000 | clustered | 16 | 0.171 | 0.079 | 0.324 | 3083089 | 2.614 | 200 | 9092 |
| 1000 | clustered | 64 | 0.069 | 0.045 | 0.238 | 4195511 | 2.511 | 200 | 8996 |
| 1000 | clustered | 256 | 0.068 | 0.045 | 0.322 | 3109453 | 2.521 | 200 | 8920 |
| 10000 | uniform | 16 | 1.554 | 0.671 | 0.298 | 3352330 | 26.201 | 200 | 12620 |
| 10000 | uniform | 64 | 0.754 | 0.519 | 0.264 | 3785011 | 27.491 | 200 | 10720 |
| 10000 | uniform | 256 | 0.422 | 0.344 | 1.369 | 730700 | 27.501 | 200 | 10288 |
| 10000 | clustered | 16 | 0.675 | 0.497 | 1.472 | 679348 | 23.511 | 200 | 10252 |
| 10000 | clustered | 64 | 0.416 | 0.347 | 2.193 | 456017 | 25.665 | 200 | 10372 |
| 10000 | clustered | 256 | 0.408 | 0.343 | 2.754 | 363102 | 25.399 | 200 | 10224 |
| 100000 | uniform | 16 | 10.366 | 11.013 | 1.422 | 703235 | 54.814 | 40 | 32556 |
| 100000 | uniform | 64 | 4.312 | 4.288 | 2.622 | 381461 | 55.175 | 40 | 24704 |
| 100000 | uniform | 256 | 3.509 | 3.418 | 24.802 | 40320 | 56.563 | 40 | 27088 |
| 100000 | clustered | 16 | 4.249 | 4.085 | 21.222 | 47121 | 48.669 | 40 | 27236 |
| 100000 | clustered | 64 | 3.529 | 3.468 | 23.914 | 41817 | 48.176 | 40 | 25352 |
| 100000 | clustered | 256 | 3.501 | 3.413 | 32.666 | 30613 | 50.700 | 40 | 25260 |
| 1000000 | uniform | 16 | 121.610 | 152.713 | 11.625 | 86022 | 112.624 | 8 | 166372 |
| 1000000 | uniform | 64 | 44.514 | 55.015 | 45.466 | 21994 | 106.933 | 8 | 182784 |
| 1000000 | uniform | 256 | 31.668 | 38.239 | 297.224 | 3364 | 105.395 | 8 | 150156 |
| 1000000 | clustered | 16 | 40.303 | 51.726 | 290.770 | 3439 | 98.252 | 8 | 163260 |
| 1000000 | clustered | 64 | 31.254 | 39.207 | 396.789 | 2520 | 95.212 | 8 | 156020 |
| 1000000 | clustered | 256 | 31.338 | 38.435 | 518.903 | 1927 | 95.393 | 8 | 153996 |


## Simulation

Fixed seed 8128, 2 warmup ticks and 8 measured ticks. Each agent queries the grid, checks collisions, updates steering and energy, then moves. Rendered mode adds batched rectangles and glFinish. Checksums match between modes for each population.

| N | Mode | Mean ms | P95 ms | TPS | Updates/s | Build ms | Query/decision ms | Peak KiB |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 100 | headless | 0.019 | 0.020 | 54017.6 | 5401756 | 0.005 | 0.013 | 8920 |
| 100 | rendered | 0.123 | 0.130 | 8149.9 | 814987 | 0.005 | 0.013 | 78976 |
| 1000 | headless | 0.236 | 0.277 | 4238.4 | 4238386 | 0.060 | 0.170 | 9120 |
| 1000 | rendered | 0.741 | 0.752 | 1348.8 | 1348808 | 0.059 | 0.158 | 79776 |
| 10000 | headless | 3.068 | 3.319 | 325.9 | 3259468 | 0.639 | 2.371 | 11416 |
| 10000 | rendered | 7.811 | 7.992 | 128.0 | 1280196 | 0.807 | 2.509 | 83384 |
| 100000 | headless | 108.914 | 116.932 | 9.2 | 918156 | 7.697 | 100.594 | 28472 |
| 100000 | rendered | 149.705 | 152.893 | 6.7 | 667982 | 8.223 | 96.276 | 113404 |


## Threshold probes

Threshold is P95 <= 16.667 ms. Binary-search probes are estimates, not guarantees. Render probes use 3x12 frames and simulation probes use 30 ticks. See raw/refinement.json.

| Kind | Mode | N | P95 ms | Pass |
| --- | --- | --- | --- | --- |
| render | rect | 37500 | 19.382 | False |
| render | rect | 31250 | 15.837 | True |
| render | rect | 34375 | 17.653 | False |
| render | rect | 32812 | 16.550 | True |
| render | circle | 3000 | 10.331 | True |
| render | circle | 4000 | 13.713 | True |
| render | circle | 4500 | 15.470 | True |
| render | circle | 4750 | 16.211 | True |
| render | line | 175000 | 22.531 | False |
| render | line | 137500 | 17.876 | False |
| render | line | 118750 | 15.776 | True |
| render | line | 128125 | 16.725 | False |
| render | textured | 17500 | 16.350 | True |
| render | textured | 21250 | 19.840 | False |
| render | textured | 19375 | 18.024 | False |
| render | textured | 18437 | 17.176 | False |
| render | moving | 37500 | 19.940 | False |
| render | moving | 31250 | 16.417 | True |
| render | moving | 34375 | 17.917 | False |
| render | moving | 32812 | 17.103 | False |
| render | mixed | 17500 | 25.863 | False |
| render | mixed | 13750 | 20.304 | False |
| render | mixed | 11875 | 17.679 | False |
| render | mixed | 10937 | 17.122 | False |
| render | batch | 37500 | 16.451 | True |
| render | batch | 43750 | 19.229 | False |
| render | batch | 40625 | 17.878 | False |
| render | batch | 39062 | 17.163 | False |
| simulation | headless | 55000 | 37.121 | False |
| simulation | headless | 32500 | 15.301 | True |
| simulation | headless | 43750 | 25.349 | False |
| simulation | headless | 38125 | 20.041 | False |
| simulation | headless | 35312 | 17.660 | False |
| simulation | rendered | 55000 | 62.377 | False |
| simulation | rendered | 32500 | 30.981 | False |
| simulation | rendered | 21250 | 18.489 | False |
| simulation | rendered | 15625 | 14.635 | True |
| simulation | rendered | 18437 | 15.796 | True |
| render | mixed | 10468 | 15.780 | True |
| render | mixed | 10702 | 16.009 | True |
| render | mixed | 10819 | 16.339 | True |
| render | mixed | 10878 | 17.032 | False |


## Observed 60 Hz boundaries

These are short-run estimates. The largest passing case and nearest larger failing case can vary with machine load. No long-run maximum is established.

| Mode | Largest pass | P95 ms | Next failure | P95 ms |
| --- | --- | --- | --- | --- |
| rect | 32812 | 16.550 | 34375 | 17.653 |
| circle | 4750 | 16.211 | 5000 | 17.208 |
| line | 118750 | 15.776 | 128125 | 16.725 |
| textured | 17500 | 16.350 | 18437 | 17.176 |
| moving | 31250 | 16.417 | 32812 | 17.103 |
| mixed | 10819 | 16.339 | 10878 | 17.032 |
| batch | 37500 | 16.451 | 39062 | 17.163 |
| simulation headless | 32500 | 15.301 | 35312 | 17.660 |
| simulation rendered | 18437 | 15.796 | 21250 | 18.489 |


Native Wayland VSync requested, rect, 1,000 objects, 60 frames, median 0.177 ms. Present/GL completion timing does not establish actual display refresh pacing.


Native Wayland VSync requested, batch, 1,000 objects, 60 frames, median 0.110 ms. Present/GL completion timing does not establish actual display refresh pacing.


Native Wayland VSync requested, mixed, 1,000 objects, 60 frames, median 0.468 ms. Present/GL completion timing does not establish actual display refresh pacing.


Charts: [rendering](charts/render.svg), [simulation](charts/simulation.svg), [spatial](charts/spatial.svg).


## Longer boundary confirmations

These unpaced runs used 300 frames or ticks at the indicated passing populations. They provide additional evidence, not a long-run guarantee. Raw samples are in [boundary-validation.jsonl](raw/boundary-validation.jsonl).

| Case | Samples | Mean ms | P95 ms | Rate/s |
| --- | --- | --- | --- | --- |
| render-line | 300 | 15.216 | 15.613 | 65.7 |
| render-batch | 300 | 16.445 | 16.617 | 60.8 |
| simulation-headless | 300 | 14.291 | 15.919 | 70.0 |
| simulation-rendered | 300 | 15.112 | 16.017 | 66.2 |
