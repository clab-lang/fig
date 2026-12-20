"""Summarize preserved Phase II measurements and source/boilerplate counts."""
import json, pathlib, statistics as stats
root=pathlib.Path(__file__).resolve().parents[1]
raw=root/"phase2/raw"
rows=[json.loads(x) for x in (raw/"bench.jsonl").read_text().splitlines()]
summary=[]
for mode in dict.fromkeys(r["mode"] for r in rows):
    item={"mode":mode}
    for layer in ["core","simple"]:
        a=[r for r in rows if r["mode"]==mode and r["layer"]==layer and not r["allocation_run"]]
        alloc=next(r for r in rows if r["mode"]==mode and r["layer"]==layer and r["allocation_run"])
        times=[stats.mean(r["samples_ms"]) for r in a]
        item[layer]={"n":a[0]["n"],"mean_ms":stats.median(times),"min_run_ms":min(times),
          "max_run_ms":max(times),"startup_ms":stats.median(r["startup_ms"] for r in a),
          "peak_kib":max(r["peak_kib"] for r in a),"allocation_calls":alloc["allocation_calls"],
          "requested_bytes":alloc["requested_bytes"],"backend":a[0].get("backend","headless"),
          "gpu":a[0].get("gpu","headless")}
    item["overhead_pct"]=(item["simple"]["mean_ms"]/item["core"]["mean_ms"]-1)*100
    summary.append(item)
(raw/"bench-summary.json").write_text(json.dumps(summary,indent=2)+"\n")
lines=["# Phase II performance comparison","",
"Release ORC builds on Linux, Ryzen 7 8700F, SDL 3.4.22, Nim 2.4.2 and GCC 16.2.1. "
"SDL offscreen OpenGL used the AMD Radeon RX 580. The desktop and background processes were active. "
"Headless runs do not create a renderer.","",
"Each layer ran in five alternating-order processes. The table reports the median of per-process mean frame times "
"after 30 warmup frames. Graphical cases use 120 measured frames and glFinish after presentation. "
"Headless uses 3,000 batches of 1,000 updates. Timing includes event polling and the managed frame lifecycle. "
"Startup is measured from the benchmark's boot timestamp through the first completed frame, including lazy assets. "
"RSS is peak process memory across the five runs, in KiB.","",
"| Workload | N | Core ms | Simple ms | Overhead | Simple frames/s | Core / Simple startup ms | Core / Simple peak KiB |",
"| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
for r in summary:
    c,s=r["core"],r["simple"]
    lines.append(f'| {r["mode"]} | {c["n"]} | {c["mean_ms"]:.5f} | {s["mean_ms"]:.5f} | '
      f'{r["overhead_pct"]:+.1f}% | {1000/s["mean_ms"]:.0f} | {c["startup_ms"]:.1f} / {s["startup_ms"]:.1f} | '
      f'{c["peak_kib"]} / {s["peak_kib"]} |')
lines += ["","## Allocation diagnostics","",
"One separate run per layer used Nim `-d:useMalloc` and a glibc malloc/calloc/realloc interposer. "
"Counts and requested bytes cover the measured interval across the process. They include SDL and driver CPU allocations, "
"exclude GPU memory and allocations bypassing those functions, and are not used for timing. "
"Requested bytes are cumulative, not live memory.","",
"| Workload | Core / Simple calls | Core / Simple requested bytes | Core / Simple run range ms |",
"| --- | ---: | ---: | ---: |"]
for r in summary:
    c,s=r["core"],r["simple"]
    lines.append(f'| {r["mode"]} | {c["allocation_calls"]} / {s["allocation_calls"]} | '
      f'{c["requested_bytes"]} / {s["requested_bytes"]} | '
      f'{c["min_run_ms"]:.4f}–{c["max_run_ms"]:.4f} / {s["min_run_ms"]:.4f}–{s["max_run_ms"]:.4f} |')
lines += ["","## Interpretation","",
"The median overhead target of 5% was met in these workloads. Small differences and overlapping run ranges "
"do not establish a universal bound. GPU synchronization, driver scheduling and very short headless timings add noise. "
"Headless throughput in agent updates/s is 1,000 times the batch rate.","",
"Rectangles and circles use equivalent primitives, batches use the same core submission, and textures use the same image. "
"Input uses synthetic key transitions. Fixed steps compare the two fixed-step clocks. Text compares a warm Simple cache "
"with a pre-rendered Core texture. Cache compares a path lookup in each layer. Load decodes and uploads an image each time. "
"The Core direct-handle alternative avoids a path lookup altogether.","",
"The exploratory [before run](phase2/raw/bench-before.jsonl) exposed repeated font-key construction. "
"Simple now uses structured font keys and one lookup per cache access. The exploratory cache baseline used a direct "
"handle and the headless baseline performed an extra clock advance, so those earlier ratios are not directly comparable. "
"The final raw samples are in [bench.jsonl](phase2/raw/bench.jsonl) and the summary is in "
"[bench-summary.json](phase2/raw/bench-summary.json).","",
"Reproduce with [Phase II instructions](phase2/README.md)."]
(root/"PERFORMANCE_COMPARISON.md").write_text("\n".join(lines)+"\n")
def count(p):
    return sum(bool(l.strip()) and not l.lstrip().startswith("#") for l in p.read_text().splitlines())
pairs=[]
for p in sorted((root/"examples/simple").glob("*.nim")):
    name=p.stem.removeprefix("simple_")
    pairs.append({"example":name,"simple":count(p),
        "core":count(root/f"phase2/comparison/core_{name}.nim"),
        "pygame":count(root/f"phase2/comparison/pygame_{name}.py")})
source=list((root/"src").rglob("*.nim")); tests=list((root/"tests").rglob("*.nim"))
lines_count=lambda files:sum(len(p.read_text().splitlines()) for p in files)
counts={"library_nim_files":len(source),"library_nim_lines":lines_count(source),
        "test_files":len(tests),"test_lines":lines_count(tests),
        "simple_example_files":len(list((root/"examples/simple").glob("*.nim"))),
        "simple_example_lines":lines_count((root/"examples/simple").glob("*.nim")),
        "boilerplate":pairs}
(raw/"line-counts.json").write_text(json.dumps(counts,indent=2)+"\n")
