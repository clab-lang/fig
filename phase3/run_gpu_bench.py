import json, os, pathlib, subprocess, sys, tempfile
root = pathlib.Path(__file__).resolve().parents[1]
work = pathlib.Path(sys.argv[1]).resolve()
work.mkdir(parents=True, exist_ok=True)
binary = work / "gpu_bench"
subprocess.run(["nim","c","-d:release","--path:src",f"--out:{binary}","phase3/gpu_bench.nim"],cwd=root,check=True)
env = dict(os.environ, SDL_VIDEODRIVER="offscreen")
rows = []
for repeat in range(3):
    sizes = [1000,10000,100000,1000000]
    if repeat % 2: sizes.reverse()
    for n in sizes:
        with (work/"stdout.txt").open("w+") as out, (work/"stderr.txt").open("w+") as err:
            p = subprocess.Popen([str(binary),str(n),"20"],cwd=root,env=env,stdout=out,stderr=err)
            _, status, usage = os.wait4(p.pid, 0)
            p.returncode = os.waitstatus_to_exitcode(status)
            if p.returncode: raise RuntimeError(f"GPU benchmark failed: {p.returncode}")
            out.seek(0)
            row = json.load(out)
        row.update(repeat=repeat, peakHostKiB=usage.ru_maxrss)
        rows.append(row)
(root/"phase3/raw/gpu.json").write_text(json.dumps(rows,indent=2)+"\n")
