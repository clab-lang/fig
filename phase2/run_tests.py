#!/usr/bin/env python3
import json,os,pathlib,re,subprocess,sys,time
root=pathlib.Path(__file__).resolve().parents[1]
work=pathlib.Path(sys.argv[1]).resolve()
asan=len(sys.argv)>2 and sys.argv[2]=="asan"
label="asan" if asan else "release"
(root/".build").mkdir(exist_ok=True)
outdir=work/label;outdir.mkdir(parents=True,exist_ok=True)
logdir=root/"phase2/raw/test-logs";logdir.mkdir(exist_ok=True)
env=os.environ.copy();env.update(SDL_VIDEODRIVER="dummy",SDL_AUDIODRIVER="dummy")
if asan: env["ASAN_OPTIONS"]="detect_leaks=1:halt_on_error=1"
results=[]
for test in sorted((root/"tests").glob("*.nim")):
    if test.stem.endswith("_phase3"): continue
    name=test.stem
    cmd=["nim","c","--path:src",f"--nimcache:{outdir/name/'cache'}",f"--out:{outdir/name/'runner'}"]
    cmd+=["-d:useMalloc","--passC:-fsanitize=address","--passL:-fsanitize=address"] if asan else ["-d:release"]
    (outdir/name).mkdir(exist_ok=True)
    start=time.monotonic()
    p=subprocess.run([*cmd,str(test)],cwd=root,env=env,capture_output=True,text=True)
    compile_s=time.monotonic()-start
    run_s=0;log=p.stdout+p.stderr
    if p.returncode==0:
        start=time.monotonic()
        p=subprocess.run([str(outdir/name/"runner")],cwd=root,env=env,capture_output=True,text=True)
        run_s=time.monotonic()-start
        log=p.stdout+p.stderr
    (logdir/f"{label}-{name}.log").write_text(log)
    results.append({"test_program":name,"exit_code":p.returncode,"passed":log.count("[OK]"),
       "failed":log.count("[FAILED]"),"skipped":log.count("[SKIPPED]"),
       "compile_s":compile_s,"run_s":run_s})
    print(label,name,p.returncode,round(run_s,3),flush=True)
(root/f"phase2/raw/tests-{label}.json").write_text(json.dumps(results,indent=2)+"\n")
if any(r["exit_code"] or r["failed"] for r in results):sys.exit(1)
