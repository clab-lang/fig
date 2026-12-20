# GPU benchmarks

Linux, Nim release ORC, SDL Vulkan, AMD Radeon RX 9060 (RADV GFX1200). Three independent processes per size ran 20 iterations of elementwise ReLU. Values are median milliseconds.

| Elements | Nim CPU | GPU persistent, completed | GPU with transfers |
| ---: | ---: | ---: | ---: |
| 1,000 | 0.0008 | 0.0441 | 0.2090 |
| 10,000 | 0.0080 | 0.0449 | 0.2662 |
| 100,000 | 0.0443 | 0.0450 | 0.6299 |
| 1,000,000 | 0.6752 | 0.0695 | 4.9314 |

Persistent time includes recording, submission and fence wait. Transfer time includes synchronous upload and download. Device initialization, pipeline creation, upload, download and peak host RSS are in [raw data](phase3/raw/gpu.json). SDL's portable path does not expose GPU timestamps or GPU memory usage. Times measure completed wall-clock work.

The crossover is workload and machine specific. At the tested sizes, persistent GPU execution first beats the CPU at 1,000,000 elements.

| Elements | Init ms | Pipeline ms | Upload ms | Download ms | Peak host KiB | Persistent million elements/s |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1,000 | 22.498 | 0.106 | 0.425 | 0.088 | 47,164 | 22.66 |
| 10,000 | 23.098 | 0.103 | 0.400 | 0.120 | 47,556 | 222.57 |
| 100,000 | 22.509 | 0.120 | 0.533 | 0.531 | 48,896 | 2222.37 |
| 1,000,000 | 22.394 | 0.108 | 1.339 | 4.403 | 62,828 | 14380.36 |

Reproduce with `python3 phase3/run_gpu_bench.py /tmp/fig_gpu_bench`. The benchmark checks GPU results against the CPU.
