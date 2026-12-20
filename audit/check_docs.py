#!/usr/bin/env python3
"""Compile standalone documentation examples, then smoke-run noninteractive ones."""
import json,os,pathlib,re,subprocess,sys,time
root=pathlib.Path(__file__).resolve().parents[1]
work=pathlib.Path(sys.argv[1]).resolve();work.mkdir(parents=True,exist_ok=True)
env=os.environ.copy();env.update(SDL_VIDEODRIVER="dummy",SDL_AUDIODRIVER="dummy")
samples=[]
for doc in [*root.glob("*.md"),*(root/"docs").rglob("*.md")]:
    for i,m in enumerate(re.finditer(r"^```nim\s*\n(.*?)^```",doc.read_text(),re.M|re.S)):
        if "import fig" not in m.group(1):continue
        path=work/f"doc_{doc.stem}_{i}.nim";path.write_text(m.group(1))
        samples.append((str(doc.relative_to(root))+f" block {i+1}",path,"while not input.quitRequested" in m.group(1)))
for path in sorted((root/"audit/doc_examples").glob("*.nim")):
    samples.append(("PDF "+path.name,path,path.stem=="guide01"))
for path in sorted((root/"examples").glob("*.nim")):
    if path.stem!="support":samples.append(("example "+path.name,path,False))
for path in sorted((root/"tools").glob("*.nim")):
    samples.append(("tool "+path.name,path,True))
results=[]
for i,(label,path,interactive) in enumerate(samples):
    out=work/f"sample-{i}"
    start=time.monotonic()
    p=subprocess.run(["nim","c","-d:release","--path:src",f"--out:{out}",str(path)],
       cwd=root,env=env,capture_output=True,text=True)
    compile_s=time.monotonic()-start
    run_code=None;run_s=0
    if p.returncode==0 and not interactive:
        start=time.monotonic()
        try:
            r=subprocess.run([str(out),"--frames:3"],cwd=root,env=env,capture_output=True,text=True,timeout=20)
            run_code=r.returncode
        except subprocess.TimeoutExpired:run_code=124
        run_s=time.monotonic()-start
    row={"sample":label,"compile_code":p.returncode,"compile_s":compile_s,
         "run_code":run_code,"run_s":run_s,"interactive":interactive}
    if p.returncode:row["error"]=p.stderr[-2000:]
    results.append(row)
(root/"audit/raw/doc-check.json").write_text(json.dumps(results,indent=2)+"\n")
print("Compiled",sum(x["compile_code"]==0 for x in results),"of",len(results),
      "smoke runs",sum(x["run_code"]==0 for x in results))
if any(x["compile_code"] or x["run_code"] not in (None,0) for x in results):sys.exit(1)
