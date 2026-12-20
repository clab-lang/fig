# Reproduce Phase IV

Run from the checkout root with Python 3.12+, Git history including 781ac03, GCC with gcov, Nim, Nimble, SDL3 3.4+, SDL3_ttf and Vulkan. Install glslang and SPIRV-Tools only for shader rebuilding. For timing, stop other benchmarks and test runners first.

~~~sh
bash phase4/bench.sh
bash phase4/spatial.sh
python3 phase4/performance.py
bash phase4/verify.sh
python3 phase4/docs.py
nimble check
bash phase4/install.sh
bash phase3/check_install.sh
python3 phase3/compile_shaders.py
nim c -d:release --path:src -o:.build/iv/stability audit/src/stability.nim
.build/iv/stability 90 >phase4/raw/stability.csv
~~~

The scripts replace corresponding current files in `phase4/raw`. Keep a copy for comparisons. `run.py` redirects the original test and benchmark scripts to preserve historical evidence. The initial timing files came from the first pass before the simulation and image changes. The UI before file came from commit 411f303. The remaining Simple timing files were refreshed with `bash phase4/recheck.sh`. CPU and GPU tests use dummy or offscreen drivers. GPU tests need real backend support. The doc runner gives each example a separate cache and uses a close event for interactive programs. Sanitizers require GCC-compatible flags. The Linux allocation probe uses glibc.

For live checks, run `nim c -d:release --path:src -r examples/phase3/particle_showcase.nim`. Drag both sliders, change effects, pause, reset and resume. Check that the graph keeps updating, that arrow keys pan after focus leaves the controls, and that resizing keeps the controls usable. Escape exits.
