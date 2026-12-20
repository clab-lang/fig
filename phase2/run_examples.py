"""Compile and smoke-test all Fig Simple and comparison programs on Linux."""
import json, os, pathlib, subprocess, sys, time
root=pathlib.Path(__file__).resolve().parents[1]
work=pathlib.Path(sys.argv[1]).resolve();work.mkdir(parents=True,exist_ok=True)
python=pathlib.Path(sys.argv[2]).absolute() if len(sys.argv)>2 else None
shim=work/"smoke_events.so"
subprocess.run(["cc","-shared","-fPIC","-O2","phase2/smoke_events.c","-o",str(shim),"-ldl"],
               cwd=root,check=True)
env=os.environ.copy()
env.update(SDL_VIDEODRIVER="dummy",SDL_AUDIODRIVER="dummy",LD_PRELOAD=str(shim),
           FIG_SMOKE_FRAMES="3",PYGAME_HIDE_SUPPORT_PROMPT="1")
rows=[]
files=sorted((root/"examples/simple").glob("*.nim"))+sorted((root/"phase2/comparison").glob("*.nim"))
for p in files:
    binary=work/p.stem
    start=time.monotonic()
    c=subprocess.run(["nim","c","-d:release","--path:src",f"--out:{binary}",str(p)],
                     cwd=root,capture_output=True,text=True)
    r=subprocess.run([str(binary)],cwd=root,env=env,capture_output=True,text=True,timeout=15) if c.returncode==0 else None
    rows.append(dict(file=str(p.relative_to(root)),compile=c.returncode,
                     run=r.returncode if r else None,seconds=time.monotonic()-start,
                     error=c.stderr[-2000:] if c.returncode else (r.stderr[-2000:] if r and r.returncode else "")))
if python:
    env.pop("LD_PRELOAD",None)
    for p in sorted((root/"phase2/comparison").glob("*.py")):
        r=subprocess.run([str(python),"phase2/pygame_smoke.py",str(p)],cwd=root,env=env,
                         capture_output=True,text=True,timeout=15)
        rows.append(dict(file=str(p.relative_to(root)),compile=None,run=r.returncode,
                         error=r.stderr[-2000:] if r.returncode else ""))
(root/"phase2/raw/examples.json").write_text(json.dumps(rows,indent=2)+"\n")
print("Programs:",len(rows),"failures:",sum(x["compile"] not in (None,0) or x["run"]!=0 for x in rows))
if any(x["compile"] not in (None,0) or x["run"]!=0 for x in rows):sys.exit(1)
