import json, os, pathlib, subprocess, sys
root = pathlib.Path(__file__).resolve().parents[1]
work = pathlib.Path(sys.argv[1]).resolve()
work.mkdir(parents=True, exist_ok=True)
binary = work / "shader_bench"
subprocess.run(["nim","c","-d:release","--path:src",f"--out:{binary}","phase3/shader_bench.nim"],cwd=root,check=True)
env = dict(os.environ, SDL_VIDEODRIVER="offscreen")
rows = []
for repeat in range(3):
    sizes = [(320,240),(800,600),(1920,1080)]
    if repeat % 2: sizes.reverse()
    for w,h in sizes:
        out = subprocess.check_output([str(binary),str(w),str(h)],cwd=root,env=env,text=True,stderr=subprocess.PIPE)
        for line in out.splitlines():
            row = json.loads(line)
            row["repeat"] = repeat
            rows.append(row)
(root/"phase3/raw/shaders.json").write_text(json.dumps(rows,indent=2)+"\n")
