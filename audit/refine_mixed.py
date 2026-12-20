#!/usr/bin/env python3
"""Refine mixed rendering after refine.py using its closest passing/failing bounds."""
import json,os,pathlib,subprocess,sys
root=pathlib.Path(__file__).resolve().parent
path=root/"raw/refinement.json"
rows=json.loads(path.read_text())
base=[json.loads(s) for s in (root/"raw/render.jsonl").read_text().splitlines()]
def p95(values):
    a=sorted(values); k=(len(a)-1)*.95; i=int(k)
    return a[i]+(a[min(i+1,len(a)-1)]-a[i])*(k-i)
cases=[(r["objects"],p95([f["completed_ms"] for run in r["runs"] for f in run["frames"]]))
       for r in base if r["mode"]=="mixed"]
cases += [(r["raw"]["objects"],r["p95_ms"]) for r in rows
          if r["kind"]=="render" and r["raw"].get("mode")=="mixed"]
low=max(n for n,t in cases if t<=1000/60)
high=min(n for n,t in cases if n>low and t>1000/60)
env=os.environ.copy()
env.update(SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy",XDG_RUNTIME_DIR=f"/run/user/{os.getuid()}")
for _ in range(4):
    if high-low<2:break
    n=(low+high)//2
    p=subprocess.run([str(pathlib.Path(sys.argv[1]).resolve()/"fig-audit-render"),
       "mixed",str(n),"unrestricted","3","12"],env=env,capture_output=True,text=True,check=True)
    raw=json.loads(p.stdout.strip().splitlines()[-1])
    q=p95([f["completed_ms"] for run in raw["runs"] for f in run["frames"]])
    rows.append({"kind":"render","p95_ms":q,"pass":q<=1000/60,"raw":raw})
    if q<=1000/60:low=n
    else:high=n
path.write_text(json.dumps(rows,indent=2)+"\n")
print("mixed pass",low,"fail",high)
