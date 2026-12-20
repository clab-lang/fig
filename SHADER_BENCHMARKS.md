# Shader benchmarks

Linux Vulkan on AMD Radeon RX 9060 (RADV GFX1200). Each value is the median of three process means in milliseconds. A process warms up once and measures five completed passes with a fence per pass. Timing includes recording, submission and waiting. It is not a GPU timestamp.

| Effect | 320×240 | 800×600 | 1920×1080 |
| --- | ---: | ---: | ---: |
| identity | 0.047 | 0.054 | 0.080 |
| grayscale | 0.046 | 0.053 | 0.080 |
| tint | 0.045 | 0.055 | 0.079 |
| pixelate | 0.045 | 0.053 | 0.075 |
| wave | 0.045 | 0.053 | 0.078 |
| blur | 0.049 | 0.069 | 0.148 |
| glow | 0.049 | 0.068 | 0.146 |
| vignette | 0.046 | 0.053 | 0.083 |
| noise | 0.046 | 0.055 | 0.087 |

Reproduce with `python3 phase3/run_shader_bench.py /tmp/fig_shader_bench`. [Raw measurements](phase3/raw/shaders.json) include backend and device. Results depend on resolution, driver and background load.
