"""Run the complete suite. GPU cases require a working SDL GPU backend."""
import json, os, pathlib, subprocess, sys, time
root = pathlib.Path(__file__).resolve().parents[1]
work = pathlib.Path(sys.argv[1]).resolve()
asan = len(sys.argv) > 2 and sys.argv[2] == "asan"
label = "asan" if asan else "release"
work.mkdir(parents=True,exist_ok=True)
(root/".build").mkdir(exist_ok=True)
rows = []
for test in sorted((root/"tests").glob("*.nim")):
    binary = work / (label+"_"+test.stem)
    cmd = ["nim","c","--path:src",f"--out:{binary}"]
    cmd += ["-d:useMalloc","--passC:-fsanitize=address","--passL:-fsanitize=address"] if asan else ["-d:release"]
    env = dict(os.environ,SDL_AUDIODRIVER="dummy",SDL_VIDEODRIVER="offscreen" if
               test.stem in ("gpu_phase3","shaders_phase3") else "dummy")
    if asan:
        # Driver allocations are outside Fig's ownership and can survive process exit.
        env["ASAN_OPTIONS"] = "halt_on_error=1:detect_leaks="+("0" if test.stem in ("gpu_phase3","shaders_phase3") else "1")
    start = time.monotonic()
    build = subprocess.run(cmd+[str(test)],cwd=root,env=env,capture_output=True,text=True)
    run = subprocess.run([str(binary)],cwd=root,env=env,capture_output=True,text=True) if not build.returncode else None
    log = (run.stdout+run.stderr) if run else (build.stdout+build.stderr)
    code = run.returncode if run else build.returncode
    (work/(label+"_"+test.stem+".log")).write_text(log)
    rows.append(dict(test=test.stem,exit=code,passed=log.count("[OK]"),
                     failed=log.count("[FAILED]"),skipped=log.count("[SKIPPED]"),
                     seconds=time.monotonic()-start))
    print(label,test.stem,code,flush=True)
(root/f"phase3/raw/tests-{label}.json").write_text(json.dumps(rows,indent=2)+"\n")
if any(r["exit"] or r["failed"] for r in rows): sys.exit(1)
