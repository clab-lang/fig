import gzip, json, os, pathlib, subprocess, sys
root = pathlib.Path(__file__).resolve().parents[1]
work = pathlib.Path(sys.argv[1]).resolve()
env = dict(os.environ,SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy")
with gzip.open(root/"phase3/raw/regression-noise.jsonl.gz","wt") as f:
    for mode,n,frames in [("empty",1,600),("headless",1000,30000)]:
        for repeat in range(12):
            for version in (["before","after"] if repeat%2 == 0 else ["after","before"]):
                out = subprocess.check_output([str(work/version),"simple",mode,str(n),str(frames)],
                                              cwd=root,env=env,text=True,stderr=subprocess.PIPE)
                row = json.loads(out.strip().splitlines()[-1])
                row.update(version=version,repeat=repeat)
                f.write(json.dumps(row)+"\n")
                f.flush()
