"""Generate measured Phase III tables from saved results."""
import gzip, json, pathlib, statistics
root = pathlib.Path(__file__).resolve().parents[1]
raw = root/"phase3/raw"
load = lambda name: json.loads((raw/name).read_text())
med = statistics.median
def write(name, text):
    (root/name).write_text(text.replace("§",chr(96)))
def mean_samples(row): return statistics.mean(row["samples_ms"])
ui = load("ui.json")
s = """# UI benchmarks

Linux, Nim release ORC, SDL dummy video and audio. Each process measures five frames of UI construction and drawing, excluding presentation. Values are medians of three process means. Widgets reuse a label and overlap across the window, a deliberately dense workload.

| Widgets | ms/frame |
| ---: | ---: |
"""
for n in [10,100,1000,10000]:
    s += f"| {n:,} | {med(r['secondsPerFrame']*1000 for r in ui if r['widgets']==n):.3f} |\n"
s += "\n| Graph points | ms/frame |\n| ---: | ---: |\n"
for n in [1000,100000,1000000]:
    s += f"| {n:,} | {med(r['secondsPerFrame']*1000 for r in ui if r['graphPoints']==n):.3f} |\n"
s += "\nReproduce with §python3 phase3/run_ui_bench.py /tmp/fig_ui_bench§. Raw data is in [ui.json](phase3/raw/ui.json). These CPU-side measurements depend on the renderer and machine. They do not measure display latency or GPU execution time.\n"
write("UI_BENCHMARKS.md",s)
gpu = load("gpu.json")
s = f"""# GPU benchmarks

Linux, Nim release ORC, SDL Vulkan, {gpu[0]['device']}. Three independent processes per size ran 20 iterations of elementwise ReLU. Values are median milliseconds.

| Elements | Nim CPU | GPU persistent, completed | GPU with transfers |
| ---: | ---: | ---: | ---: |
"""
for n in sorted({r["n"] for r in gpu}):
    g=[r for r in gpu if r["n"]==n]
    vals=[med(r[k] for r in g)*1000 for k in ("cpuSeconds","persistentCompletedSeconds","transferIterationSeconds")]
    s+=f"| {n:,} | {vals[0]:.4f} | {vals[1]:.4f} | {vals[2]:.4f} |\n"
s += """
Persistent time includes recording, submission and fence wait. Transfer time includes synchronous upload and download. Device initialization, pipeline creation, upload, download and peak host RSS are in [raw data](phase3/raw/gpu.json). SDL's portable path does not expose GPU timestamps or GPU memory usage. Times measure completed wall-clock work.

The crossover is workload and machine specific. At the tested sizes, persistent GPU execution first beats the CPU at """
winners=[n for n in sorted({r["n"] for r in gpu}) if med(r["persistentCompletedSeconds"] for r in gpu if r["n"]==n)<med(r["cpuSeconds"] for r in gpu if r["n"]==n)]
s += (f"{winners[0]:,} elements." if winners else "none of the measured sizes.")
s += """

| Elements | Init ms | Pipeline ms | Upload ms | Download ms | Peak host KiB | Persistent million elements/s |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
"""
for n in sorted({r["n"] for r in gpu}):
    g=[r for r in gpu if r["n"]==n]
    vals=[med(r[k] for r in g)*1000 for k in ("initSeconds","pipelineSeconds","uploadSeconds","downloadSeconds")]
    rss=med(r["peakHostKiB"] for r in g)
    rate=n/med(r["persistentCompletedSeconds"] for r in g)/1e6
    s+=f"| {n:,} | {vals[0]:.3f} | {vals[1]:.3f} | {vals[2]:.3f} | {vals[3]:.3f} | {rss:,.0f} | {rate:.2f} |\n"
s += "\nReproduce with §python3 phase3/run_gpu_bench.py /tmp/fig_gpu_bench§. The benchmark checks GPU results against the CPU.\n"
write("GPU_BENCHMARKS.md",s)
sh = load("shaders.json")
s = f"""# Shader benchmarks

Linux Vulkan on {sh[0]['device']}. Each value is the median of three process means in milliseconds. A process warms up once and measures five completed passes with a fence per pass. Timing includes recording, submission and waiting. It is not a GPU timestamp.

| Effect | 320×240 | 800×600 | 1920×1080 |
| --- | ---: | ---: | ---: |
"""
for effect in ["identity","grayscale","tint","pixelate","wave","blur","glow","vignette","noise"]:
    values=[med(r["seconds"]*1000 for r in sh if r["effect"]==effect and r["width"]==w) for w in [320,800,1920]]
    s+=f"| {effect} | {values[0]:.3f} | {values[1]:.3f} | {values[2]:.3f} |\n"
s += "\nReproduce with §python3 phase3/run_shader_bench.py /tmp/fig_shader_bench§. [Raw measurements](phase3/raw/shaders.json) include backend and device. Results depend on resolution, driver and background load.\n"
write("SHADER_BENCHMARKS.md",s)
reg=[json.loads(line) for line in (raw/"regression.jsonl").read_text().splitlines()]
s="""# Phase III regression

The same Phase II Simple benchmark was compiled at commit §781ac03§ and at the current revision. Five alternating-order processes per version and workload ran with SDL offscreen OpenGL. The table compares medians of per-process mean frame times. Ranges show current process means in milliseconds.

| Workload | Phase II ms | Current ms | Change | Current range ms |
| --- | ---: | ---: | ---: | ---: |
"""
for mode in dict.fromkeys(r["mode"] for r in reg):
    groups=[[mean_samples(r) for r in reg if r["mode"]==mode and r["version"]==v] for v in ["before","after"]]
    a,b=map(med,groups)
    s+=f"| {mode} | {a:.5f} | {b:.5f} | {(b/a-1)*100:+.1f}% | {min(groups[1]):.5f}–{max(groups[1]):.5f} |\n"
alloc=load("alloc-regression.json")
same=sum(1 for mode in dict.fromkeys(r["mode"] for r in alloc)
         if len({(r["calls"],r["bytes"]) for r in alloc if r["mode"]==mode})==1)
with gzip.open(raw/"regression-noise.jsonl.gz","rt") as f:
    noise=[json.loads(line) for line in f]
s+="\nAn extended 12-process comparison investigated the empty and headless workloads. "
for mode in ["empty","headless"]:
    a,b=[med(mean_samples(r) for r in noise if r["mode"]==mode and r["version"]==v) for v in ["before","after"]]
    s+=f"{mode.capitalize()} changed from {a:.6f} to {b:.6f} ms ({(b/a-1)*100:+.1f}%). "
s+=f"Separate glibc allocation diagnostics matched call and requested-byte counts in {same} of 11 measured workloads."
s+="\n\nAcross the primary runs, median startup and peak host RSS were "
for v in ["before","after"]:
    group=[r for r in reg if r["version"]==v]
    s+=f"{v} {med(r['startup_ms'] for r in group):.2f} ms and {med(r['peak_kib'] for r in group):,.0f} KiB, "
s=s.rstrip(", ") + " respectively.\n\n"
s+="""
The preliminary headless run showed a small persistent slowdown. Disassembly showed vector arithmetic crossing function boundaries. Explicit inline annotations removed those calls and improved the measured headless loop. The original exploratory same-path, CPU-pinned result is retained in [headless-samepath.json](phase3/raw/headless-samepath.json). Timing remains sensitive to code layout and system load. The target is a measurement goal, with no universal guarantee.

GPU and UI modules are opt-in. No GPU initialization or UI frame processing occurs in the benchmark. Raw measurements are in [phase3/raw](phase3/raw/). Reproduce using [Phase III instructions](phase3/README.md).
"""
write("PHASE_III_REGRESSION.md",s)
release,asan=load("tests-release.json"),load("tests-asan.json")
cov=load("coverage.json")
nim=[v for k,v in cov.items() if k.endswith(".nim")]
covered=sum(v["covered_lines"] for v in nim)
total=sum(v["mapped_lines"] for v in nim)
src=list((root/"src").rglob("*.nim"))
native=[p for p in (root/"src/fig").glob("*") if p.suffix in (".c",".h")]
tests=list((root/"tests").glob("*.nim"))
count=lambda paths: sum(len(p.read_text().splitlines()) for p in paths)
docs=load("docs.json")
s=f"""# Fig Phase III report

## Implementation

Optional §fig/ui§ provides immediate-mode controls, layouts, text editing, graphs and themes. §fig/gpu§ provides SDL GPU device discovery, typed storage buffers, reusable transfers, compute pipelines, batches, fences and asynchronous readback. §fig/shaders§ provides explicit graphics pipelines, RGBA8 render targets, samplers, scissoring, uploads, fullscreen effects and GPU windows. The particle showcase uses GPU compute output directly in a vertex shader.

The existing Simple and Core APIs remain available. GPU and UI initialization are opt-in. The showcase uses separate control and GPU output windows because SDL renderer and GPU swapchain ownership cannot be shared.

## Verification

Release passed {sum(r['passed'] for r in release)} tests and AddressSanitizer passed {sum(r['passed'] for r in asan)} across {len(release)} programs each, with {sum(r['failed']+r['skipped'] for r in release+asan)} failed or skipped tests. GPU sanitizer runs disable leak detection for driver allocations. Other sanitizer runs enable it. {len(docs)} documentation examples and {len(load("examples.json"))} standalone examples compiled and ran. The isolated Nimble install verified bundled shader assets and module loading.

CPU references validate vector addition, scaling, ReLU, matrix multiplication, reduction, particles and cellular automata, including partial workgroups. Tests also cover 3D dispatch, repeated passes, asynchronous reads, resource lifetime, UI interaction and clipping, rendered pixels, scissoring, GPU window resize and compute-to-render camera transforms.

Mapped Nim coverage is {covered} of {total} lines ({100*covered/total:.1f}%). This is gcov's generated-C source mapping, including template expansions and excluding uninstrumented lines.

## Measurements

See [GPU benchmarks](GPU_BENCHMARKS.md), [UI benchmarks](UI_BENCHMARKS.md), [shader benchmarks](SHADER_BENCHMARKS.md) and [regression results](PHASE_III_REGRESSION.md). GPU timings include completion waits. The CPU/GPU crossover is workload specific. Transfer overhead can outweigh compute savings.

Tested hardware was AMD Radeon RX 9060 through Vulkan/RADV on Linux, SDL 3.4.22 and Nim 2.4.2. Vulkan enumeration also reported RX 580 and llvmpipe. SDL selected the RX 9060 for the measured device. The offscreen video driver allowed compute and swapchain tests without a desktop.

## Limitations and technical debt

- D3D12, Metal, Windows and macOS are unverified. Graphics currently accepts SPIR-V only. Compute accepts caller-supplied SDL-supported formats.
- Physical desktop presentation, IME composition, clipboard behavior and controller hardware need manual verification. Offscreen swapchain testing does not establish display pacing.
- SDL does not expose a portable physical-adapter selector, GPU timestamps or GPU memory accounting through this path. Timing includes host submission and fence waits.
- Shader binding counts and local sizes are explicit metadata. Full shader reflection is not implemented. Uniform blocks require matching layout.
- GPU rendering does not yet reproduce all Simple shapes, text and UI in one GPU window. The explicit pipeline path uses triangle lists and vertex storage buffers without configurable depth or vertex attributes.
- GPU resources require explicit cleanup before device shutdown. Close GPU devices before shutting down a surrounding Fig session.

## Source size

The library contains {count(src):,} physical Nim lines across {len(src)} files. Native C and header files contain {count(native):,} lines across {len(native)} files. Tests contain {count(tests):,} lines across {len(tests)} Nim files. Counts include blank lines and comments and exclude vendored code, fixtures and generated output.

## Reproduction

See [Phase III instructions](phase3/README.md). Raw measurements and test summaries are in [phase3/raw](phase3/raw/).
"""
write("PHASE_III_REPORT.md",s)
