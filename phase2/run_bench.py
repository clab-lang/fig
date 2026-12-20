"""Run release timing and separate glibc allocation diagnostics on Linux."""
import json, os, pathlib, subprocess, sys, time
root=pathlib.Path(__file__).resolve().parents[1]
binary=pathlib.Path(sys.argv[1]).resolve()
counter=pathlib.Path(sys.argv[2]).resolve()
alloc_binary=pathlib.Path(sys.argv[3]).resolve()
env=os.environ.copy()
env.update(SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy",
           XDG_RUNTIME_DIR=f"/run/user/{os.getuid()}")
cases={"empty":1,"rect":1000,"circle":100,"batch":1000,"texture":100,
       "input":1000,"fixed":1000,"headless":1000,"text":50,"cache":1000,"load":1}
out=root/"phase2/raw/bench.jsonl"
with out.open("w") as f:
    for mode,n in cases.items():
        frames=3000 if mode=="headless" else 120
        for repeat in range(6):
            for layer in (["simple","core"] if repeat%2==0 else ["core","simple"]):
                e=env.copy()
                if repeat==5:e["LD_PRELOAD"]=str(counter)
                p=subprocess.run([str(alloc_binary if repeat==5 else binary),layer,mode,str(n),str(frames)],cwd=root,
                                 env=e,capture_output=True,text=True,timeout=180,check=True)
                row=json.loads(p.stdout.strip().splitlines()[-1])
                row.update(repeat=repeat,allocation_run=repeat==5)
                f.write(json.dumps(row)+"\n");f.flush()
        print(mode,"complete",flush=True)
