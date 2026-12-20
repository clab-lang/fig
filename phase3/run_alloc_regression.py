import json, os, pathlib, subprocess, sys
root = pathlib.Path(__file__).resolve().parents[1]
work = pathlib.Path(sys.argv[1]).resolve()
shim = work/"alloc-counter.so"
subprocess.run(["cc","-shared","-fPIC","-O2","-std=c11",str(root/"phase2/alloc_counter.c"),"-o",str(shim)],check=True)
for label, source in [("before",work/"baseline"),("after",root)]:
    subprocess.run(["nim","c","-d:release","-d:useMalloc",f"--path:{source/'src'}",
                    f"--out:{work/(label+'_alloc')}",str(source/"phase2/bench.nim")],cwd=source,check=True)
env = dict(os.environ,SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy",LD_PRELOAD=str(shim))
cases = {"empty":1,"rect":1000,"circle":100,"batch":1000,"texture":100,
         "input":1000,"fixed":1000,"headless":1000,"text":50,"cache":1000,"load":1}
rows = []
for mode,n in cases.items():
    for version in ("before","after"):
        frames = 3000 if mode == "headless" else 120
        out = subprocess.check_output([str(work/(version+"_alloc")),"simple",mode,str(n),str(frames)],
                                      cwd=root,env=env,text=True,stderr=subprocess.PIPE)
        row = json.loads(out.strip().splitlines()[-1])
        rows.append(dict(mode=mode,version=version,calls=row["allocation_calls"],bytes=row["requested_bytes"]))
(root/"phase3/raw/alloc-regression.json").write_text(json.dumps(rows,indent=2)+"\n")
