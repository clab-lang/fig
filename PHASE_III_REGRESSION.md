# Phase III regression

The same Phase II Simple benchmark was compiled at commit `781ac03` and at the current revision. Five alternating-order processes per version and workload ran with SDL offscreen OpenGL. The table compares medians of per-process mean frame times. Ranges show current process means in milliseconds.

| Workload | Phase II ms | Current ms | Change | Current range ms |
| --- | ---: | ---: | ---: | ---: |
| empty | 0.00669 | 0.00630 | -5.8% | 0.00620–0.00651 |
| rect | 0.57882 | 0.58118 | +0.4% | 0.58020–0.58328 |
| circle | 0.50130 | 0.50145 | +0.0% | 0.49971–0.50304 |
| batch | 0.50085 | 0.50272 | +0.4% | 0.50124–0.50461 |
| texture | 0.16314 | 0.16292 | -0.1% | 0.16210–0.16412 |
| input | 0.05336 | 0.05560 | +4.2% | 0.05545–0.05750 |
| fixed | 0.05275 | 0.05197 | -1.5% | 0.05061–0.05284 |
| headless | 0.00380 | 0.00084 | -77.9% | 0.00084–0.00084 |
| text | 0.10672 | 0.10665 | -0.1% | 0.10502–0.10830 |
| cache | 0.02070 | 0.02092 | +1.1% | 0.01919–0.02166 |
| load | 0.06421 | 0.06283 | -2.1% | 0.06172–0.06497 |

An extended 12-process comparison investigated the empty and headless workloads. Empty changed from 0.006512 to 0.006595 ms (+1.3%). Headless changed from 0.003799 to 0.000839 ms (-77.9%). Separate glibc allocation diagnostics matched call and requested-byte counts in 11 of 11 measured workloads.

Across the primary runs, median startup and peak host RSS were before 124.79 ms and 72,316 KiB, after 123.94 ms and 72,436 KiB respectively.


The preliminary headless run showed a small persistent slowdown. Disassembly showed vector arithmetic crossing function boundaries. Explicit inline annotations removed those calls and improved the measured headless loop. The original exploratory same-path, CPU-pinned result is retained in [headless-samepath.json](phase3/raw/headless-samepath.json). Timing remains sensitive to code layout and system load. The target is a measurement goal, with no universal guarantee.

GPU and UI modules are opt-in. No GPU initialization or UI frame processing occurs in the benchmark. Raw measurements are in [phase3/raw](phase3/raw/). Reproduce using [Phase III instructions](phase3/README.md).
