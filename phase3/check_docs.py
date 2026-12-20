import json, os, pathlib, re, subprocess, sys
root = pathlib.Path(__file__).resolve().parents[1]
work = pathlib.Path(sys.argv[1]).resolve()
work.mkdir(parents=True,exist_ok=True)
shim = work/"smoke.so"
subprocess.run(["cc","-shared","-fPIC","-O2","phase2/smoke_events.c","-o",str(shim),"-ldl"],cwd=root,check=True)
env = dict(os.environ,SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy",
           LD_PRELOAD=str(shim),FIG_SMOKE_FRAMES="3")
run_dir = work/"run"
run_dir.mkdir(exist_ok=True)
for name in ["examples","phase3"]:
    if not (run_dir/name).exists(): (run_dir/name).symlink_to(root/name,target_is_directory=True)
rows = []
for name in ["README.md","BEGINNER_GUIDE.md","CHEATSHEET.md","docs/simple.md",
             "docs/ui.md","docs/gpu.md","docs/shaders.md","docs/gpu_architecture.md","docs/shader_toolchain.md"]:
    pattern = r"^(?:```|~~~)nim\n(.*?)^(?:```|~~~)"
    for i,match in enumerate(re.finditer(pattern,(root/name).read_text(),re.M|re.S)):
        source = work/f"doc_{len(rows)}.nim"
        source.write_text(match.group(1))
        binary = source.with_suffix("")
        build = subprocess.run(["nim","c","-d:release","--path:src",f"--out:{binary}",str(source)],
                               cwd=root,capture_output=True,text=True)
        run = subprocess.run([str(binary)],cwd=run_dir,env=env,capture_output=True,text=True,timeout=30) if not build.returncode else None
        rows.append(dict(document=name,block=i+1,compile=build.returncode,run=run.returncode if run else None,
                         error=build.stderr[-1500:] if build.returncode else (run.stderr[-1500:] if run and run.returncode else "")))
(root/"phase3/raw/docs.json").write_text(json.dumps(rows,indent=2)+"\n")
print(len(rows),"blocks,",sum(r["compile"] != 0 or r["run"] != 0 for r in rows),"failures")
if any(r["compile"] or r["run"] for r in rows): sys.exit(1)
