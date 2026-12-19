# Resource and reliability audit

## Automated checks

All 40 tests passed in both release and AddressSanitizer builds. The sanitizer build uses malloc and leak detection. No sanitizer diagnostics were observed in these executions. This is limited evidence and does not prove absence of leaks. Valgrind was attempted earlier and could not start because the system loader debug symbols were unavailable.

Resource tests cover 100 initialization/shutdown cycles, repeated dummy-driver windows and textures, a 4096×4096 surface and texture, ownership mismatches, idempotent close, access after close, malformed images, missing files, locked surfaces and exception cleanup. The 4096×4096 test is not a GPU memory limit test. Native window resizing and fullscreen were checked separately.

## Sustained run

The final run completed 900.017 seconds and 54,001 ticks with exit code zero. Across 90 intervals, throughput ranged from 59.996 to 60.004 TPS. Mean work time per interval ranged from 0.091 to 0.120 ms. RSS and high-water RSS remained 9,444 KiB throughout. No crash or performance degradation was observed.

The workload updates 1,000 moving sprites, rebuilds the grid, executes 16 queries per tick and periodically creates and closes a surface. It targets 60 ticks per second. Linux process RSS, high-water RSS, CPU time and work time are sampled every ten seconds. Raw samples are in [stability.csv](raw/stability.csv). Earlier partial files correspond to runs stopped after subsequent code changes and are excluded from the final duration.

## Ownership and limitations

Window textures retain their owner. Closing a window while textures exist is rejected. Explicit close is useful for deterministic shutdown, and ORC handles release resources on destruction. Surface access is guarded while locked. Texture ownership mismatch and cleanup after exceptions are tested.

RSS includes allocator behavior and shared library accounting. Stable RSS in one workload does not exclude small leaks, GPU driver leaks or long-term fragmentation. The sustained run does not exercise audio, native window churn or every allocation path. No GPU memory profiler was used.
