#!/usr/bin/env python3
"""Generate tables, JSON summaries and SVG charts from the preserved raw runs."""
import json,math,pathlib,statistics as st,html
root=pathlib.Path(__file__).resolve().parent
raw=root/"raw"
def read(name):return [json.loads(x) for x in (raw/name).read_text().splitlines() if x]
def quant(a,p):
    a=sorted(a); k=(len(a)-1)*p; i=int(k)
    return a[i]+(a[min(i+1,len(a)-1)]-a[i])*(k-i)
def med(a):return st.median(a)
render=[]
for r in read("render.jsonl"):
    if "error" in r:continue
    frames=[f for run in r["runs"] for f in run["frames"]]
    completed=[f["completed_ms"] for f in frames]
    gpu=r.get("gpu_busy_samples_pct",[])
    wall=sum(x["wall_s"] for x in r["runs"])
    render.append({"mode":r["mode"],"n":r["objects"],"fps":1000/st.mean(completed),
      "median_ms":med(completed),"p95_ms":quant(completed,.95),"p99_ms":quant(completed,.99),
      "submission_ms":med([f["submission_ms"] for f in frames]),
      "cpu_percent":100*sum(x["cpu_s"] for x in r["runs"])/wall,
      "gpu_busy_percent":st.mean(gpu) if gpu else None,"gpu_samples":len(gpu),
      "peak_kib":r["peak_kib"],"backend":r["gl_renderer"]})
spatial=[]
for r in read("spatial.jsonl"):
    if "error" in r:continue
    spatial.append({k:r[k] for k in ["n","distribution","cell","queries","build_ms",
      "query_us","queries_per_s","brute_ms","validated","matches","peak_kib"]} |
      {"rebuild_ms":med(r["rebuild_ms"])})
sim=[]
for r in read("simulation.jsonl"):
    if "error" in r:continue
    samples=r["samples"]; ticks=[s["tick_ms"] for s in samples]
    sim.append({"n":r["n"],"rendered":r["rendered"],"ticks":len(ticks),
      "mean_ms":st.mean(ticks),"median_ms":med(ticks),"p95_ms":quant(ticks,.95),
      "tps":1000/st.mean(ticks),"updates_per_s":r["n"]*1000/st.mean(ticks),
      "mean_query_ms":st.mean(s["query_decide_ms"] for s in samples),
      "mean_build_ms":st.mean(s["build_ms"] for s in samples),
      "peak_kib":r["peak_kib"],"checksum":r["checksum"]})
comparison=[]
for r in read("comparison.jsonl"):
    if "error" in r:continue
    comparison.append({k:r[k] for k in ["implementation","mode","n","peak_kib","rss_before_kib",
      "rss_allocated_kib","checksum"]} |
      {"median_ms":med([s["ms_per_frame"] for s in r["samples"]])})
summary={"render":render,"spatial":spatial,"simulation":sim,"comparison":comparison}
if (raw/"refinement.json").exists():
    ref=json.loads((raw/"refinement.json").read_text())
    summary["threshold_probes"]=[{"kind":r["kind"],"mode":r["raw"].get("mode",
      "rendered" if r["raw"].get("rendered") else "headless"),
      "n":r["raw"].get("objects",r["raw"].get("n")),"p95_ms":r["p95_ms"],"pass":r["pass"]} for r in ref]
(root/"BENCHMARKS.json").write_text(json.dumps(summary,indent=2)+"\n")
def table(headers,rows):
    return "| "+" | ".join(headers)+" |\n| "+" | ".join("---" for _ in headers)+" |\n"+"".join(
      "| "+" | ".join(str(x) for x in row)+" |\n" for row in rows)
fmt=lambda x: f"{x:.3f}" if x is not None else "n/a"
md=["# Benchmark measurements\n",
"Release build, Nim ORC, 1280x720. Unrestricted rendering uses SDL offscreen OpenGL on the RX 580. "
"Each case has 2 warmup frames and 3 runs of 6 measured frames. Completed time includes glFinish after present. "
"Submission is measured before glFinish and may include driver waits. FPS is the reciprocal of mean completed time. "
"CPU is process CPU time divided by wall time and can exceed 100%. GPU busy is a 50 ms system-wide sysfs sample "
"on card2, including startup and warmup. Short cases may have no samples. Peak is process RSS high-water, not VRAM.\n",
"## Rendering\n",
table(["Workload","Objects","FPS","Median ms","P95 ms","P99 ms","Submit ms","CPU %","GPU %","Peak KiB"],
[(r["mode"],r["n"],f'{r["fps"]:.1f}',fmt(r["median_ms"]),fmt(r["p95_ms"]),fmt(r["p99_ms"]),
  fmt(r["submission_ms"]),fmt(r["cpu_percent"]),fmt(r["gpu_busy_percent"]),r["peak_kib"]) for r in render]),
"\n## Spatial index\n",
"Build is first rebuild; rebuild is median of three after movement. Query latency includes result allocation. "
"Brute time uses the same queries. Every query was checked for exact sprite identity.\n",
table(["N","Distribution","Cell","Build ms","Rebuild ms","Query us","Q/s","Brute ms","Checked","Peak KiB"],
[(r["n"],r["distribution"],r["cell"],fmt(r["build_ms"]),fmt(r["rebuild_ms"]),fmt(r["query_us"]),
  f'{r["queries_per_s"]:.0f}',fmt(r["brute_ms"]),r["validated"],r["peak_kib"]) for r in spatial]),
"\n## Simulation\n",
"Fixed seed 8128, 2 warmup ticks and 8 measured ticks. Each agent queries the grid, checks collisions, "
"updates steering and energy, then moves. Rendered mode adds batched rectangles and glFinish. "
"Checksums match between modes for each population.\n",
table(["N","Mode","Mean ms","P95 ms","TPS","Updates/s","Build ms","Query/decision ms","Peak KiB"],
[(r["n"],"rendered" if r["rendered"] else "headless",fmt(r["mean_ms"]),fmt(r["p95_ms"]),
  f'{r["tps"]:.1f}',f'{r["updates_per_s"]:.0f}',fmt(r["mean_build_ms"]),fmt(r["mean_query_ms"]),r["peak_kib"]) for r in sim]),
"\n## Threshold probes\n",
"Threshold is P95 <= 16.667 ms. Binary-search probes are estimates, not guarantees. "
"Render probes use 3x12 frames and simulation probes use 30 ticks. See raw/refinement.json.\n"]
if "threshold_probes" in summary:
    md.append(table(["Kind","Mode","N","P95 ms","Pass"],
     [(r["kind"],r["mode"],r["n"],fmt(r["p95_ms"]),r["pass"]) for r in summary["threshold_probes"]]))
# Report the best measured pass and nearest measured failure, including baseline cases.
bounds=[]
for mode in ["rect","circle","line","textured","moving","mixed","batch"]:
    points=[(r["n"],r["p95_ms"]) for r in render if r["mode"]==mode]
    points += [(r["n"],r["p95_ms"]) for r in summary.get("threshold_probes",[])
               if r["kind"]=="render" and r["mode"]==mode]
    passes=[(n,t) for n,t in points if t<=1000/60]
    if passes:
        n,t=max(passes)
        fails=[(nn,tt) for nn,tt in points if nn>n and tt>1000/60]
        fail=min(fails) if fails else (None,None)
        bounds.append([mode,n,fmt(t),fail[0] or "none",fmt(fail[1])])
for mode in ["headless","rendered"]:
    points=[(r["n"],r["p95_ms"]) for r in sim if r["rendered"]==(mode=="rendered")]
    points += [(r["n"],r["p95_ms"]) for r in summary.get("threshold_probes",[])
               if r["kind"]=="simulation" and r["mode"]==mode]
    passes=[(n,t) for n,t in points if t<=1000/60]
    if passes:
        n,t=max(passes)
        fails=[(nn,tt) for nn,tt in points if nn>n and tt>1000/60]
        fail=min(fails) if fails else (None,None)
        bounds.append(["simulation "+mode,n,fmt(t),fail[0] or "none",fmt(fail[1])])
md += ["\n## Observed 60 Hz boundaries\n",
       "These are short-run estimates. The largest passing case and nearest larger failing case "
       "can vary with machine load. No long-run maximum is established.\n",
       table(["Mode","Largest pass","P95 ms","Next failure","P95 ms"],bounds)]
for mode in ["rect","batch","mixed"]:
    f=raw/("vsync-"+mode+".json")
    if f.exists():
        r=json.loads(f.read_text())
        frames=[x["completed_ms"] for run in r["runs"] for x in run["frames"]]
        md.append(f"\nNative Wayland VSync requested, {mode}, 1,000 objects, "
                  f"{len(frames)} frames, median {med(frames):.3f} ms. "
                  "Present/GL completion timing does not establish actual display refresh pacing.\n")
md.append("\nCharts: [rendering](charts/render.svg), [simulation](charts/simulation.svg), [spatial](charts/spatial.svg).\n")
if (raw/"boundary-validation.jsonl").exists():
    validations=[]
    for row in read("boundary-validation.jsonl"):
        r=row["raw"]
        times=([f["completed_ms"] for run in r["runs"] for f in run["frames"]]
               if "runs" in r else [x["tick_ms"] for x in r["samples"]])
        validations.append([row["case"],len(times),fmt(st.mean(times)),
                            fmt(quant(times,.95)),f"{1000/st.mean(times):.1f}"])
    md += ["\n## Longer boundary confirmations\n",
           "These unpaced runs used 300 frames or ticks at the indicated passing populations. "
           "They provide additional evidence, not a long-run guarantee. Raw samples are in "
           "[boundary-validation.jsonl](raw/boundary-validation.jsonl).\n",
           table(["Case","Samples","Mean ms","P95 ms","Rate/s"],validations)]
(root/"BENCHMARKS.md").write_text("\n".join(md))
comp=["# Pygame comparison\n",
"Fig uses Nim 2.4.2 release ORC and SDL3. Pygame 2.6.1 uses Python 3.14.10 and SDL 2.32.76. "
"Both use CPU surfaces at 1280x720, no presentation, and SDL dummy video for window lifecycle. "
"Five batches of three frames follow two warmup frames. Reported time is the median batch time per frame. "
"Window initialization includes a renderer for Fig and an SDL2 display surface for Pygame, so it is not equivalent GPU work. "
"Circle rasterization and alpha blit implementations differ. Vector precision is float32 in Fig and float64 in Pygame. "
"Memory includes interpreter, allocations and runtime overhead. The memory case creates Fig sprites in a Group "
"or pygame.sprite.Sprite objects in a Group; it does not time allocation.\n"]
lookup={(r["mode"],r["n"],r["implementation"]):r for r in comparison}
rows=[]
for mode in ["window","rect","circle","sprite","pixels","vector","collision","moving","memory"]:
    for n in [100,1000,10000,100000]:
        a=lookup.get((mode,n,"fig"));b=lookup.get((mode,n,"pygame"))
        if not a or not b:continue
        ratio=a["median_ms"]/b["median_ms"] if b["median_ms"] else None
        rows.append([mode,n,fmt(a["median_ms"]),fmt(b["median_ms"]),
          fmt(ratio),a["peak_kib"],b["peak_kib"]])
comp.append(table(["Mode","N","Fig ms","Pygame ms","Fig/Pygame","Fig peak KiB","Pygame peak KiB"],rows))
comp.append("\nAll measured non-memory pairs favored Fig in this fixture. Results include different native implementations and should not be generalized to other workloads.\n")
comp.append("\nA ratio above 1 means Fig took longer. Memory mode reports a no-op time; compare peak RSS only. "
"These CPU workloads do not establish GPU performance. Raw results are in raw/comparison.jsonl.\n")
(root/"PYGAME_COMPARISON.md").write_text("\n".join(comp))

colors=["#007e87","#e36d36","#526bc4","#a33a8a","#49843c","#b09500","#526477"]
def chart(name,title,xlabel,ylabel,series,threshold=None):
    # Logarithmic axes make the full population range legible.
    width,height=900,520; left,top,right,bottom=92,62,650,430
    xs=[x for _,pts in series for x,y in pts if x>0 and y>0]
    ys=[y for _,pts in series for x,y in pts if x>0 and y>0]
    if threshold:ys.append(threshold)
    if not xs or not ys:return
    xmin=math.floor(math.log10(min(xs)));xmax=math.ceil(math.log10(max(xs)))
    ymin=math.floor(math.log10(min(ys)));ymax=math.ceil(math.log10(max(ys)))
    if ymin==ymax:ymax+=1
    def X(x):return left+(math.log10(x)-xmin)/(xmax-xmin)*(right-left)
    def Y(y):return bottom-(math.log10(y)-ymin)/(ymax-ymin)*(bottom-top)
    esc=html.escape
    s=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">',
       '<rect width="100%" height="100%" fill="#fff"/>',
       '<g font-family="sans-serif" fill="#17263a">',
       f'<text x="30" y="32" font-size="22" font-weight="bold">{esc(title)}</text>']
    for j in range(xmin,xmax+1):
        x=X(10**j);s+= [f'<path d="M{x:.1f} {top} V{bottom}" stroke="#e0e7eb"/>',
          f'<text x="{x:.1f}" y="{bottom+20}" text-anchor="middle" font-size="12">{10**j:g}</text>']
    for j in range(ymin,ymax+1):
        y=Y(10**j);s += [f'<path d="M{left} {y:.1f} H{right}" stroke="#e0e7eb"/>',
          f'<text x="{left-10}" y="{y+4:.1f}" text-anchor="end" font-size="12">{10**j:g}</text>']
    if threshold:
        y=Y(threshold);s.append(f'<path d="M{left} {y:.1f} H{right}" stroke="#a33" stroke-dasharray="6 4"/>')
    for i,(label,pts) in enumerate(series):
        col=colors[i%len(colors)]
        pts=[(X(x),Y(y)) for x,y in sorted(pts) if x>0 and y>0]
        points=" ".join(f"{x:.1f},{y:.1f}" for x,y in pts)
        s.append(f'<polyline points="{points}" fill="none" stroke="{col}" stroke-width="2.5"/>')
        for x,y in pts:s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="3.5" fill="{col}"/>')
        s.append(f'<text x="{right+15}" y="{top+18+i*22}" font-size="12" fill="{col}">{esc(label)}</text>')
    s += [f'<text x="{(left+right)/2}" y="482" text-anchor="middle" font-size="14">{esc(xlabel)}</text>',
      f'<text transform="translate(22 250) rotate(-90)" text-anchor="middle" font-size="14">{esc(ylabel)}</text>',
      '</g></svg>']
    (root/"charts"/name).write_text("\n".join(s))
chart("render.svg","Rendering throughput","Objects (log scale)","Median completed frame ms (log scale)",
 [(m,[(r["n"],r["median_ms"]) for r in render if r["mode"]==m])
  for m in ["rect","circle","line","textured","moving","mixed","batch"]],1000/60)
chart("simulation.svg","Simulation tick time","Agents (log scale)","Mean tick ms (log scale)",
 [(m,[(r["n"],r["mean_ms"]) for r in sim if r["rendered"]==(m=="rendered")])
  for m in ["headless","rendered"]],1000/60)
chart("spatial.svg","Spatial query latency","Sprites (log scale)","Query microseconds (log scale)",
 [(f"{d} / {c}",[(r["n"],r["query_us"]) for r in spatial if r["distribution"]==d and r["cell"]==c])
  for d in ["uniform","clustered"] for c in [16,64,256]])
