# GPU benchmarks

Measured on Linux with SDL 3.4.22, Nim 2.4.2 release ORC, and AMD Radeon RX 9060 through Vulkan/RADV. SDL offscreen video was used without a window. Three independent processes per size ran 20 iterations. Values below are medians in milliseconds for elementwise ReLU.

| Elements | Nim CPU | GPU persistent, completed | GPU with transfers |
| ---: | ---: | ---: | ---: |
| 1,000 | 0.0008 | 0.0433 | 0.2103 |
| 10,000 | 0.0080 | 0.0443 | 0.2191 |
| 100,000 | 0.0799 | 0.0462 | 0.5841 |
| 1,000,000 | 0.5173 | 0.0659 | 4.9340 |

Persistent time includes command recording, submission and fence wait. Transfer time includes synchronous upload and download. Device initialization, pipeline creation, upload, download and peak host RSS are recorded per process in [raw data](phase3/raw/gpu.json). No GPU timestamp or portable GPU memory measurement is available through this SDL path. These are completed wall-clock measurements, not hardware timestamps.

Persistent GPU execution is slower at 1,000 and 10,000 elements and faster at 100,000 and 1 million in this run. The observed crossover lies between 10,000 and 100,000. Transfer-every-iteration remained slower at all measured sizes. Results vary by device and workload.

Reproduce with `python3 phase3/run_gpu_bench.py /tmp/fig_gpu_bench`. The benchmark checks GPU output against CPU output.
