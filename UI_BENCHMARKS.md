# UI benchmarks

Linux, Nim 2.4.2 release ORC, SDL 3.4.22 dummy video and audio. Each process measures five frames of UI construction and drawing, excluding presentation. Table values are the median of three process means. Widget tests reuse a label and overlap widgets across the window. They measure a deliberately dense workload.

| Widgets | ms/frame |
| ---: | ---: |
| 10 | 0.161 |
| 100 | 0.494 |
| 1,000 | 3.863 |
| 10,000 | 37.469 |

| Graph points | ms/frame |
| ---: | ---: |
| 1,000 | 0.176 |
| 100,000 | 0.448 |
| 1,000,000 | 2.921 |

Reproduce with `python3 phase3/run_ui_bench.py /tmp/fig_ui_bench`. Raw results are in [phase3/raw/ui.json](phase3/raw/ui.json). These CPU-side measurements depend on the renderer and machine. They do not measure display latency or GPU execution time.
