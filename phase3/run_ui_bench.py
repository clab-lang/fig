import json, os, pathlib, subprocess, sys
root = pathlib.Path(__file__).resolve().parents[1]
work = pathlib.Path(sys.argv[1]).resolve()
work.mkdir(parents=True, exist_ok=True)
binary = work / "ui_bench"
subprocess.run(["nim","c","-d:release","--path:src",f"--out:{binary}","phase3/ui_bench.nim"], cwd=root, check=True)
env = dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_AUDIODRIVER="dummy")
rows = []
for repeat in range(3):
    cases = [(n,0) for n in (10,100,1000,10000)] + [(0,n) for n in (1000,100000,1000000)]
    if repeat % 2: cases.reverse()
    for n, size in cases:
        out = subprocess.check_output([str(binary),str(n),str(size)], cwd=root, env=env, text=True)
        _, _, seconds = out.strip().split(",")
        rows.append(dict(repeat=repeat, widgets=n, graphPoints=size, secondsPerFrame=float(seconds)))
(root/"phase3/raw/ui.json").write_text(json.dumps(rows, indent=2)+"\n")
