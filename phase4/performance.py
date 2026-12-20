"""Create the performance tables from complete saved runs."""
import statistics as st, json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
raw=root/'phase4/raw'
def lines(path): return [json.loads(s) for s in path.read_text().splitlines()]
def data(path): return json.loads(path.read_text())
def time(row): return st.mean(row['samples_ms'])
def median(rows,field): return st.median(r[field] for r in rows)
def select(rows,**filters):
    return [r for r in rows if all(r[k]==v for k,v in filters.items())]
def ms(rows,**filters):
    return st.median(time(r) for r in select(rows,**filters))
def delta(a,b):return f'{100*(b/a-1):+.2f}%'
layers=select(lines(raw/'layers.jsonl'),allocation_run=False)
early=select(lines(raw/'initial-layers.jsonl'),allocation_run=False)
reg=lines(raw/'regression.jsonl')
prior=lines(root/'phase3/raw/regression.jsonl')
assert len(layers)==len(reg)==len(prior)==len(early)==110
out=['''# Phase IV performance

Linux x86-64, release ORC, Nim 2.4.2, SDL 3.4.22. The original Phase II harness uses offscreen OpenGL on the RX 580 and waits for completed draws. Each layer ran in five alternating-order processes after warmup. Each process measured 120 frames or 3,000 headless batches. Entries are medians of process means in milliseconds. The final column shows the full range of Simple process means.

The first run exceeded 5% in four cases. I separated loading from the frequent image cache hit and inlined simulation clock forwarding. All cases were repeated. Input uses the same underlying event routines and its timing varied without a targeted change. The rerun estimates typical costs on this host. It cannot isolate the effect of those changes from timing noise.

| Workload | Initial overhead | Core | Simple | Final overhead | Simple range |
|---|---:|---:|---:|---:|---:|''']
modes=list(dict.fromkeys(r['mode'] for r in reg))
for m in modes:
    a,b,c,d=[ms(rows,mode=m,layer=l) for rows in [early,layers] for l in ['core','simple']]
    means=list(map(time,select(layers,mode=m,layer='simple')))
    out.append(f'| {m} | {delta(a,b)} | {c:.6f} | {d:.6f} | {delta(c,d)} | {min(means):.6f}–{max(means):.6f} |')
out.append('''
## Simple across versions

This separate run alternates the Phase II commit 781ac03 and current Simple. Phase III is historical. Compare the paired columns first. The Phase II Simple versus Core maximum was about 3.4%. The current maximum is close to the 5% target and individual samples can exceed it.

| Mode | II rebuilt | III saved | IV | IV vs II | IV vs III |
|---|---:|---:|---:|---:|---:|''')
for m in modes:
    a,b,c=ms(reg,mode=m,version='before'),ms(prior,mode=m,version='after'),ms(reg,mode=m,version='after')
    out.append(f'| {m} | {a:.6f} | {b:.6f} | {c:.6f} | {delta(a,c)} | {delta(b,c)} |')
alloc=data(raw/'alloc-regression.json')
same=sum(len({(r['calls'],r['bytes']) for r in select(alloc,mode=m)})==1 for m in modes)
out.append(f'\nSeparate glibc diagnostics matched allocation calls and requested bytes in {same}/11 cases. These counts include SDL. Across graphical processes the medians were')
for v in ['before','after']:
    group=[r for r in reg if r['version']==v and r['mode']!='headless']
    out.append(f"- {v} — startup {median(group,'startup_ms'):.2f} ms, peak RSS {median(group,'peak_kib'):,.0f} KiB")
out.append('''
## UI and spatial searches

The old caption lookup built two identical strings with decimal color channels. The revised key pairs the message with four packed bytes. The widget benchmark reuses labels and draws overlapping controls without presentation. Each median represents three processes of five frames. Small changes are sensitive to font setup and system load.

| Widgets / graph samples | III ms | IV before ms | IV after ms | Change within IV |
|---|---:|---:|---:|---:|''')
for name,counts in [('widgets',[10,100,1000,10000]),('graphPoints',[1000,100000,1000000])]:
    for n in counts:
        a,b,c=[1000*median(select(data(path),**{name:n}),'secondsPerFrame') for path in [root/'phase3/raw/ui.json',raw/'ui-before.json',raw/'ui.json']]
        out.append(f'| {n:,} {name.replace("graphPoints", "graph samples")} | {a:.4f} | {b:.4f} | {c:.4f} | {delta(b,c)} |')
for dist,old in [('uniform',0.264),('clustered',2.193)]:
    sample=select(lines(raw/'spatial.jsonl'),distribution=dist)
    assert len(sample)==3 and all(r['validated']==200 for r in sample)
    out.append(f"\nWith 10,000 {dist} sprites in 64-pixel cells, median query time was {median(sample,'query_us'):.3f} µs versus {old:.3f} µs in Phase I. Median rebuild took {st.median(x for r in sample for x in r['rebuild_ms']):.3f} ms. Each run checked 200 queries against a full scan.")
out.append('''
## Compute and effects

Vulkan on the RX 9060. Three processes per size with 20 ReLU iterations. Persistent work includes submission and completion waits. Full transfers include upload and readback. All times are milliseconds.

| Elements | CPU | III persistent | IV persistent | IV with transfers | Init | Pipeline | Upload | Download | Peak KiB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|''')
for n in [1000,10000,100000,1000000]:
    g=select(data(raw/'gpu.json'),n=n)
    old=select(data(root/'phase3/raw/gpu.json'),n=n)
    values=[median(g,'cpuSeconds'),median(old,'persistentCompletedSeconds')]+[median(g,k+'Seconds') for k in ['persistentCompleted','transferIteration','init','pipeline','upload','download']]
    out.append(f'| {n:,} | '+' | '.join(f'{v*1000:.5f}' for v in values)+f" | {median(g,'peakHostKiB'):,} |")
out.append('''
Upload and download can dominate a small operation. Keep data on the device between passes. The device startup samples include a cold outlier. Shader figures below are completed milliseconds per pass, median of three process means. SDL does not provide portable device memory or timestamp data here.

| Effect | 320×240 | 800×600 | 1920×1080 | 1080p vs III |
|---|---:|---:|---:|---:|''')
sh=data(raw/'shaders.json')
for effect in dict.fromkeys(r['effect'] for r in sh):
    times=[median(select(sh,effect=effect,width=w),'seconds')*1000 for w in [320,800,1920]]
    old=median(select(data(root/'phase3/raw/shaders.json'),effect=effect,width=1920),'seconds')*1000
    out.append(f'| {effect} | '+' | '.join(f'{t:.4f}' for t in times)+f' | {delta(old,times[-1])} |')
out.append('\nSee [raw results](phase4/raw/) and [reproduction](phase4/README.md).')
(root/'PERFORMANCE_FINAL.md').write_text('\n'.join(out)+'\n')
