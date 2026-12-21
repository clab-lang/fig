# macOS validation

Run from the repository root on an Apple Silicon desktop. The desktop and GPU checks need a graphical session.

~~~sh
bash scripts/test.sh
bash scripts/examples.sh
bash scripts/install-smoke.sh
bash phase5/install_metal.sh
nim c -d:release --path:src -r tests/gpu_phase3.nim
nim c -d:release --path:src -r tests/shaders_phase3.nim
nim c -d:release --path:src -r phase5/metal_native.nim
python3 phase5/docs.py
python3 phase5/run_desktop.py .build/desktop-evidence --seconds 930
nim c -d:release --path:src -r phase5/ecosystem.nim
nim c -d:release --path:src -r examples/phase3/particle_showcase.nim
python3 phase5/bench.py
~~~

The desktop fixture shows shapes, text, a rotating transparent texture, input and UI controls. Move with WASD or arrows, use F to enter fullscreen and Escape to exit. Test window resizing, minimization, restoration, focus and native close separately. The audio controls play and stop a looping WAV. The process sampler records CPU and resident memory every five seconds. The application logs FPS every five seconds and exits after the requested duration.

The ecosystem fixture is independent of Eden. It demonstrates steering, mutation, reproduction, starvation, renewable food, collisions, textures and click-to-feed behavior.

The documentation runner uses a test-only macOS event interposer to close interactive examples. GPU tests use the actual Metal driver. AddressSanitizer can be run with `--passC:-fsanitize=address --passL:-fsanitize=address`. Disable leak detection for driver-owned allocations when needed and record that limitation.

The benchmark uses release builds, 30 warmup frames and 120 measured frames for the layer comparison. It repeats each case three times and reports median and P95. Rendering measurements include presentation and are sensitive to the desktop compositor. Compute measurements wait on a fence. The largest tested workload whose P95 is at most 16.67 ms is the measured 60 FPS candidate.
