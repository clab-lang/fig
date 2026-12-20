# Pygame comparison

Fig uses Nim 2.4.2 release ORC and SDL3. Pygame 2.6.1 uses Python 3.14.10 and SDL 2.32.76. Both use CPU surfaces at 1280x720, no presentation, and SDL dummy video for window lifecycle. Five batches of three frames follow two warmup frames. Reported time is the median batch time per frame. Window initialization includes a renderer for Fig and an SDL2 display surface for Pygame, so it is not equivalent GPU work. Circle rasterization and alpha blit implementations differ. Vector precision is float32 in Fig and float64 in Pygame. Memory includes interpreter, allocations and runtime overhead. The memory case creates Fig sprites in a Group or pygame.sprite.Sprite objects in a Group; it does not time allocation.

| Mode | N | Fig ms | Pygame ms | Fig/Pygame | Fig peak KiB | Pygame peak KiB |
| --- | --- | --- | --- | --- | --- | --- |
| window | 100 | 0.042 | 0.224 | 0.186 | 13376 | 23972 |
| window | 1000 | 0.042 | 0.193 | 0.215 | 13348 | 24348 |
| window | 10000 | 0.041 | 0.189 | 0.219 | 13568 | 26212 |
| window | 100000 | 0.044 | 0.201 | 0.218 | 16564 | 43444 |
| rect | 100 | 0.066 | 0.089 | 0.744 | 12620 | 23788 |
| rect | 1000 | 0.133 | 0.314 | 0.424 | 12788 | 24224 |
| rect | 10000 | 0.763 | 2.589 | 0.295 | 13040 | 26140 |
| rect | 100000 | 3.192 | 24.014 | 0.133 | 15832 | 43400 |
| circle | 100 | 0.089 | 0.100 | 0.893 | 12752 | 24140 |
| circle | 1000 | 0.355 | 0.464 | 0.763 | 12916 | 24228 |
| circle | 10000 | 2.867 | 3.901 | 0.735 | 13132 | 25788 |
| circle | 100000 | 16.625 | 35.473 | 0.469 | 15948 | 43524 |
| sprite | 100 | 0.074 | 0.097 | 0.764 | 12776 | 24196 |
| sprite | 1000 | 0.190 | 0.364 | 0.524 | 12864 | 24288 |
| sprite | 10000 | 1.433 | 2.983 | 0.480 | 13140 | 26308 |
| sprite | 100000 | 8.855 | 26.045 | 0.340 | 15932 | 43660 |
| pixels | 100 | 0.059 | 0.075 | 0.779 | 12788 | 24260 |
| pixels | 1000 | 0.060 | 0.224 | 0.270 | 12712 | 23872 |
| pixels | 10000 | 0.076 | 1.687 | 0.045 | 12984 | 25748 |
| pixels | 100000 | 0.241 | 16.884 | 0.014 | 15824 | 43736 |
| vector | 100 | 0.000 | 0.007 | 0.058 | 8756 | 20544 |
| vector | 1000 | 0.003 | 0.061 | 0.042 | 8668 | 20108 |
| vector | 10000 | 0.024 | 0.609 | 0.039 | 9020 | 22600 |
| vector | 100000 | 0.240 | 6.336 | 0.038 | 11784 | 39976 |
| collision | 100 | 0.000 | 0.005 | 0.092 | 8628 | 20336 |
| collision | 1000 | 0.003 | 0.046 | 0.060 | 8632 | 20252 |
| collision | 10000 | 0.025 | 0.459 | 0.055 | 8968 | 22232 |
| collision | 100000 | 0.255 | 4.933 | 0.052 | 11772 | 40140 |
| moving | 100 | 0.001 | 0.027 | 0.029 | 8764 | 20168 |
| moving | 1000 | 0.006 | 0.290 | 0.021 | 8772 | 20500 |
| moving | 10000 | 0.060 | 2.952 | 0.020 | 9080 | 22612 |
| moving | 100000 | 0.600 | 25.617 | 0.023 | 11860 | 39744 |
| memory | 100 | 0.000 | 0.000 | 0.338 | 8724 | 19896 |
| memory | 1000 | 0.000 | 0.000 | 0.326 | 8924 | 20260 |
| memory | 10000 | 0.000 | 0.001 | 0.291 | 10176 | 27412 |
| memory | 100000 | 0.000 | 0.000 | 0.351 | 26764 | 89352 |


All measured non-memory pairs favored Fig in this fixture. Results include different native implementations and should not be generalized to other workloads.


A ratio above 1 means Fig took longer. Memory mode reports a no-op time; compare peak RSS only. These CPU workloads do not establish GPU performance. Raw results are in raw/comparison.jsonl.
