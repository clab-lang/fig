#!/usr/bin/env python3
import json,os,pathlib,subprocess,sys
root=pathlib.Path(__file__).resolve().parent
binary=pathlib.Path(sys.argv[1]).resolve()
python=pathlib.Path(sys.argv[2]).absolute()
env=os.environ.copy()
env.update(SDL_VIDEODRIVER="dummy",SDL_AUDIODRIVER="dummy",PYGAME_HIDE_SUPPORT_PROMPT="1",
           XDG_RUNTIME_DIR=f"/run/user/{os.getuid()}")
with (root/"raw"/"comparison.jsonl").open("w") as out:
    for mode in ["window","rect","circle","sprite","pixels","vector","collision","moving","memory"]:
        for n in [100,1000,10000,100000]:
            for impl,cmd in [("fig",[str(binary)]),("pygame",[str(python),str(root/"pygame_compare.py")])]:
                try:
                    p=subprocess.run([*cmd,mode,str(n)],env=env,capture_output=True,text=True,timeout=180)
                    if p.returncode: row={"implementation":impl,"mode":mode,"n":n,"error":p.stderr[-2000:]}
                    else: row=json.loads(p.stdout.strip().splitlines()[-1])
                except (ValueError,subprocess.TimeoutExpired) as e:
                    row={"implementation":impl,"mode":mode,"n":n,"error":str(e)}
                out.write(json.dumps(row)+"\n");out.flush()
                print(impl,mode,n,"ERROR" if "error" in row else "ok",flush=True)
