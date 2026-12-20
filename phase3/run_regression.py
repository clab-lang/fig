"""Compare the unactivated Simple API against the Phase II commit on Linux."""
import io, json, os, pathlib, subprocess, sys, tarfile
root = pathlib.Path(__file__).resolve().parents[1]
work = pathlib.Path(sys.argv[1]).resolve()
work.mkdir(parents=True, exist_ok=True)
baseline = work / "baseline"
baseline.mkdir(exist_ok=True)
archive = subprocess.check_output(["git","archive","781ac03"],cwd=root)
with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
    tar.extractall(baseline,filter="data")
bins = {}
for label, source in [("before",baseline),("after",root)]:
    binary = work / label
    subprocess.run(["nim","c","-d:release",f"--path:{source/'src'}",f"--out:{binary}",
                    str(source/"phase2/bench.nim")],cwd=source,check=True)
    bins[label] = binary
env = dict(os.environ,SDL_VIDEODRIVER="offscreen",SDL_AUDIODRIVER="dummy")
cases = {"empty":1,"rect":1000,"circle":100,"batch":1000,"texture":100,
         "input":1000,"fixed":1000,"headless":1000,"text":50,"cache":1000,"load":1}
with (root/"phase3/raw/regression.jsonl").open("w") as f:
    for mode,n in cases.items():
        for repeat in range(5):
            for label in (["before","after"] if repeat%2 == 0 else ["after","before"]):
                frames = 3000 if mode == "headless" else 120
                out = subprocess.check_output([str(bins[label]),"simple",mode,str(n),str(frames)],
                                              cwd=root,env=env,text=True,stderr=subprocess.PIPE)
                row = json.loads(out.strip().splitlines()[-1])
                row.update(version=label,repeat=repeat)
                f.write(json.dumps(row)+"\n")
                f.flush()
        print(mode,flush=True)
