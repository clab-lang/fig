# UI benchmarks

Linux, Nim release ORC, SDL dummy video and audio. Each process measures five frames of UI construction and drawing, excluding presentation. Values are medians of three process means. Widgets reuse a label and overlap across the window, a deliberately dense workload.

| Widgets | ms/frame |
| ---: | ---: |
| 10 | 0.159 |
| 100 | 0.479 |
| 1,000 | 3.893 |
| 10,000 | 37.173 |

| Graph points | ms/frame |
| ---: | ---: |
| 1,000 | 0.177 |
| 100,000 | 0.435 |
| 1,000,000 | 2.780 |

Reproduce with `python3 phase3/run_ui_bench.py /tmp/fig_ui_bench`. Raw data is in [ui.json](phase3/raw/ui.json). These CPU-side measurements depend on the renderer and machine. They do not measure display latency or GPU execution time.
