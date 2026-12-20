"""Compile and smoke-test complete Nim examples in the Phase II documentation."""
import json, os, pathlib, re, subprocess, sys
root=pathlib.Path(__file__).resolve().parents[1]
work=pathlib.Path(sys.argv[1]).resolve();work.mkdir(parents=True,exist_ok=True)
shim=work/"smoke_events.so"
subprocess.run(["cc","-shared","-fPIC","-O2","phase2/smoke_events.c","-o",str(shim),"-ldl"],
               cwd=root,check=True)
env=os.environ.copy()
env.update(SDL_VIDEODRIVER="dummy",SDL_AUDIODRIVER="dummy",LD_PRELOAD=str(shim),FIG_SMOKE_FRAMES="3")
rows=[]
for name in ["README.md","docs/simple.md","CHEATSHEET.md","SIMPLICITY_REPORT.md"]:
    for i,m in enumerate(re.finditer(r"^\x60\x60\x60nim\n(.*?)^\x60\x60\x60", (root/name).read_text(),re.M|re.S)):
        code=m.group(1)
        p=work/f"doc_{len(rows)}.nim";p.write_text(code)
        binary=p.with_suffix("")
        c=subprocess.run(["nim","c","-d:release","--path:src",f"--out:{binary}",str(p)],
                         cwd=root,capture_output=True,text=True)
        r=subprocess.run([str(binary)],cwd=root,env=env,capture_output=True,text=True,timeout=20) if not c.returncode else None
        rows.append(dict(document=name,block=i+1,compile=c.returncode,run=r.returncode if r else None,
                         error=c.stderr[-2000:] if c.returncode else (r.stderr[-2000:] if r and r.returncode else "")))
(root/"phase2/raw/docs.json").write_text(json.dumps(rows,indent=2)+"\n")
print("Documentation blocks:",len(rows),"failures:",sum(x["compile"]!=0 or x["run"]!=0 for x in rows))
if any(x["compile"] or x["run"]!=0 for x in rows):sys.exit(1)
