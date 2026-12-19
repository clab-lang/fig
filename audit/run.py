#!/usr/bin/env python3
"""Run release-built Fig audit executables. Pass a binary directory and a suite."""
import json, os, pathlib, statistics, subprocess, sys, time

bindir=pathlib.Path(sys.argv[1]).resolve()
suite=sys.argv[2]
root=pathlib.Path(__file__).resolve().parent
env=os.environ.copy()
env.update(SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy",
           XDG_RUNTIME_DIR=f"/run/user/{os.getuid()}")
sizes=[100,1000,5000,10000,25000,50000,100000,250000]
gpu=pathlib.Path(os.environ.get("FIG_GPU_BUSY_PATH","/sys/class/drm/card2/device/gpu_busy_percent"))

def run(exe,args,monitor=False):
    start=time.monotonic()
    p=subprocess.Popen([str(bindir/exe),*map(str,args)],stdout=subprocess.PIPE,
                       stderr=subprocess.PIPE,text=True,env=env)
    busy=[]
    while p.poll() is None:
        if monitor:
            try: busy.append(int(gpu.read_text().strip()))
            except (OSError,ValueError): pass
        if time.monotonic()-start>300:
            p.kill()
            out,err=p.communicate()
            return {"error":"timeout","stderr":err[-2000:]}
        time.sleep(.05)
    out,err=p.communicate()
    if p.returncode:
        return {"error":f"exit {p.returncode}","stderr":err[-2000:]}
    try: data=json.loads(out.strip().splitlines()[-1])
    except (ValueError,IndexError): return {"error":"invalid JSON","stdout":out[-2000:],"stderr":err[-2000:]}
    if monitor: data["gpu_busy_samples_pct"]=busy
    if err: data["stderr"]=err[-2000:]
    return data

if suite=="render":
    jobs=[("fig-audit-render",[mode,n,"unrestricted",3,6],True)
          for mode in ["rect","circle","line","textured","moving","mixed","batch"] for n in sizes]
elif suite=="spatial":
    jobs=[("fig-audit-spatial",[n,dist,cell],False)
          for n in [100,1000,10000,100000,1000000]
          for dist in ["uniform","clustered"] for cell in [16,64,256]]
elif suite=="simulation":
    jobs=[("fig-audit-simulation",[n,mode,8],False)
          for n in [100,1000,10000,100000] for mode in ["headless","rendered"]]
else: raise SystemExit("unknown suite")
with (root/"raw"/f"{suite}.jsonl").open("w") as f:
    for exe,args,monitor in jobs:
        row=run(exe,args,monitor)
        row["args"]=args
        f.write(json.dumps(row)+"\n");f.flush()
        print(suite,args,"ERROR "+row["error"] if "error" in row else "ok",flush=True)
