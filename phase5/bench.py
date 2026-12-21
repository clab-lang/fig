"""Run after closing other benchmarks. Output contains raw frame samples."""
from pathlib import Path
import json
import os
import statistics
import subprocess

root = Path(__file__).resolve().parents[1]
work = root / ".build/macos-bench"
work.mkdir(parents=True, exist_ok=True)
for name, source in [("layers", "phase2/bench.nim"),
                     ("ui", "phase5/ui_bench.nim"), ("gpu", "phase5/gpu_bench.nim")]:
    subprocess.run(["nim", "c", "-d:release", "--path:src",
                    "--nimcache:" + str(work / "cache"),
                    "--out:" + str(work / name), source], cwd=root, check=True)
env = dict(os.environ, SDL_AUDIODRIVER="dummy")
env.pop("SDL_VIDEODRIVER", None)
rows = []
cases = [(mode, n) for mode in ("empty", "rect", "batch", "circle", "texture", "text", "fixed", "headless")
         for n in ((100, 1000, 10000) if mode in ("rect", "batch", "circle", "texture", "headless") else (1000,))]
for repeat in range(3):
    for mode, n in (cases if repeat % 2 == 0 else reversed(cases)):
        for layer in (("core", "simple") if repeat % 2 == 0 else ("simple", "core")):
            p = subprocess.run([str(work / "layers"), layer, mode, str(n), "120"],
                               cwd=root, env=env, capture_output=True, text=True, check=True)
            row = json.loads(p.stdout.strip().splitlines()[-1])
            row["repeat"] = repeat
            rows.append(row)
    for binary, sizes in [("ui", (10, 100, 1000)), ("gpu", (1000, 10000, 100000, 1000000))]:
        for n in sizes:
            p = subprocess.run([str(work / binary), str(n)], cwd=root, env=env,
                               capture_output=True, text=True, check=True)
            row = json.loads(p.stdout.strip().splitlines()[-1])
            row["repeat"] = repeat
            rows.append(row)
(work / "raw.json").write_text(json.dumps(rows))
summary = []
for key in sorted({(r.get("layer", ""), r["mode"], r["n"]) for r in rows}):
    runs = [r for r in rows if (r.get("layer", ""), r["mode"], r["n"]) == key]
    samples = sorted(x for r in runs for x in r["samples_ms"])
    summary.append(dict(layer=key[0], mode=key[1], n=key[2],
                        median_ms=statistics.median(samples),
                        p95_ms=samples[min(len(samples)-1, int(len(samples)*0.95))],
                        peak_kib=max(r.get("peak_kib", -1) for r in runs),
                        backend=runs[0].get("backend", "headless" if key[1] == "headless" else "unknown"),
                        cpu_ms_per_frame=(statistics.median(r["cpu_s"] * 1000 / r["frames"] for r in runs)
                                          if all("cpu_s" in r for r in runs) else None)))
(work / "summary.json").write_text(json.dumps(summary, indent=2))
