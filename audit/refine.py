#!/usr/bin/env python3
"""Additional threshold probes. Threshold is p95 completed frame/tick <= 16.667 ms."""
import json,os,pathlib,statistics,subprocess,sys
root=pathlib.Path(__file__).resolve().parent
bindir=pathlib.Path(sys.argv[1]).resolve()
env=os.environ.copy()
env.update(SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy",
           XDG_RUNTIME_DIR=f"/run/user/{os.getuid()}")
def p95(a):
    a=sorted(a); k=(len(a)-1)*.95; i=int(k)
    return a[i]+(a[min(i+1,len(a)-1)]-a[i])*(k-i)
def run(binary,args):
    p=subprocess.run([str(bindir/binary),*map(str,args)],env=env,text=True,capture_output=True,timeout=300)
    if p.returncode:raise RuntimeError(p.stderr[-2000:])
    return json.loads(p.stdout.strip().splitlines()[-1])
out=[]
base=[json.loads(s) for s in (root/"raw/render.jsonl").read_text().splitlines()]
for mode in ["rect","circle","line","textured","moving","mixed","batch"]:
    cases=sorted([x for x in base if x["mode"]==mode],key=lambda x:x["objects"])
    def frame95(x):return p95([f["completed_ms"] for r in x["runs"] for f in r["frames"]])
    good=[x["objects"] for x in cases if frame95(x)<=1000/60]
    low=max(good,default=0)
    high=min((x["objects"] for x in cases if x["objects"]>low),default=low)
    for _ in range(4):
        if high-low<2:break
        n=(low+high)//2
        row=run("fig-audit-render",[mode,n,"unrestricted",3,12])
        q=frame95(row);out.append({"kind":"render","p95_ms":q,"pass":q<=1000/60,"raw":row})
        if q<=1000/60:low=n
        else:high=n
for mode in ["headless","rendered"]:
    low,high=10000,100000
    for _ in range(5):
        n=(low+high)//2
        row=run("fig-audit-simulation",[n,mode,30])
        q=p95([s["tick_ms"] for s in row["samples"]])
        out.append({"kind":"simulation","p95_ms":q,"pass":q<=1000/60,"raw":row})
        if q<=1000/60:low=n
        else:high=n
(root/"raw/refinement.json").write_text(json.dumps(out,indent=2)+"\n")
