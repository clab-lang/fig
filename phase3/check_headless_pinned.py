"""Optional Linux CPU-affinity diagnostic for small headless timing differences."""
import json, os, pathlib, statistics, subprocess, sys
root = pathlib.Path(__file__).resolve().parents[1]
work = pathlib.Path(sys.argv[1]).resolve()
cpu = min(os.sched_getaffinity(0))
env = dict(os.environ,SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy")
rows = []
for repeat in range(12):
    for version in (["before","after"] if repeat%2 == 0 else ["after","before"]):
        out = subprocess.check_output(["taskset","-c",str(cpu),str(work/version),"simple",
                                       "headless","1000","30000"],cwd=root,env=env,text=True,stderr=subprocess.PIPE)
        row = json.loads(out.strip().splitlines()[-1])
        rows.append(dict(version=version,repeat=repeat,cpu=cpu,
                         meanMs=statistics.mean(row["samples_ms"]),cpuSeconds=row["cpu_s"],
                         checksum=row["checksum"]))
(root/"phase3/raw/headless-pinned.json").write_text(json.dumps(rows,indent=2)+"\n")
