#!/usr/bin/env python3
"""Longer confirmation runs at the observed short-run 60 Hz boundaries."""
import json,os,pathlib,subprocess,sys
root=pathlib.Path(__file__).resolve().parent
bins=pathlib.Path(sys.argv[1]).resolve()
env=os.environ.copy()
env.update(SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy",XDG_RUNTIME_DIR=f"/run/user/{os.getuid()}")
jobs=[("render-line",["fig-audit-render","line",118750,"unrestricted",1,300]),
      ("render-batch",["fig-audit-render","batch",37500,"unrestricted",1,300]),
      ("simulation-headless",["fig-audit-simulation",32500,"headless",300]),
      ("simulation-rendered",["fig-audit-simulation",18437,"rendered",300])]
with (root/"raw/boundary-validation.jsonl").open("w") as out:
    for label,args in jobs:
        p=subprocess.run([str(bins/args[0]),*map(str,args[1:])],env=env,
                         capture_output=True,text=True,timeout=300,check=True)
        data=json.loads(p.stdout.strip().splitlines()[-1])
        out.write(json.dumps({"case":label,"raw":data})+"\n");out.flush()
        print(label,flush=True)
