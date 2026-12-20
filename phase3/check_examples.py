import json, os, pathlib, subprocess, sys
root = pathlib.Path(__file__).resolve().parents[1]
work = pathlib.Path(sys.argv[1]).resolve()
work.mkdir(parents=True,exist_ok=True)
shim=work/"smoke.so"
subprocess.run(["cc","-shared","-fPIC","-O2","phase2/smoke_events.c","-o",str(shim),"-ldl"],cwd=root,check=True)
env=dict(os.environ,SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy",
         LD_PRELOAD=str(shim),FIG_SMOKE_FRAMES="3")
rows=[]
for source in sorted((root/"examples/phase3").glob("*.nim")):
    binary=work/source.stem
    build=subprocess.run(["nim","c","-d:release","-d:smokeTest","--path:src",f"--out:{binary}",str(source)],
                         cwd=root,capture_output=True,text=True)
    run=subprocess.run([str(binary)],cwd=root,env=env,capture_output=True,text=True,timeout=60) if not build.returncode else None
    rows.append(dict(example=source.name,compile=build.returncode,run=run.returncode if run else None,
                     error=build.stderr[-1500:] if build.returncode else (run.stderr[-1500:] if run and run.returncode else "")))
(root/"phase3/raw/examples.json").write_text(json.dumps(rows,indent=2)+"\n")
print(len(rows),"examples,",sum(r["compile"] != 0 or r["run"] != 0 for r in rows),"failures")
if any(r["compile"] or r["run"] for r in rows): sys.exit(1)
