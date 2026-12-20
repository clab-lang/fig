"""Build public HTML and check each standalone Nim block in tracked Markdown."""
from pathlib import Path
import json, os, re, subprocess, concurrent.futures
root=Path(__file__).resolve().parents[1]
os.chdir(root)
work=root/'.build/iv/docs'
work.mkdir(parents=True,exist_ok=True)
shim=work/'smoke.so'
subprocess.run(['cc','-shared','-fPIC','-O2','phase2/smoke_events.c','-o',shim,'-ldl'],check=True)
env=dict(os.environ,SDL_VIDEODRIVER='offscreen',SDL_AUDIODRIVER='dummy',LD_PRELOAD=str(shim),FIG_SMOKE_FRAMES='3')
def verify(item):
    i,(path,index,code)=item
    folder=work/str(i)
    folder.mkdir(exist_ok=True)
    for name in ['examples','phase3']:
        if not (folder/name).exists(): (folder/name).symlink_to(root/name)
    source=folder/'lesson.nim'
    source.write_text(code)
    row=dict(document=str(path),block=index)
    for step,cmd in [('compile',['nim','c','--parallelBuild:2','--nimcache:'+str(folder/'cache'),'--path:'+str(root/'src'),source]),('run',[folder/'lesson'])]:
        try:
            result=subprocess.run(cmd,cwd=folder,env=env if step=='run' else None,timeout=90,capture_output=True,text=True)
            row[step]=result.returncode
            if result.returncode:
                row['error']=(result.stdout+result.stderr)[-900:]
                break
        except subprocess.TimeoutExpired:
            row[step]='timeout'
            break
    print(i,path,index,row.get('run'),flush=True)
    return row
paths=sorted([Path(s) for s in subprocess.check_output(['git','ls-files','--cached','--others','--exclude-standard','*.md'],text=True).splitlines()])
items=[(p,i,m[1]) for p in paths for i,m in enumerate(re.finditer(r'^(?:```|~~~)nim\n(.*?)^(?:```|~~~)',p.read_text(),re.M|re.S),1)]
with concurrent.futures.ThreadPoolExecutor(4) as pool:
    rows=list(pool.map(verify,enumerate(items)))
Path('phase4/raw/docs.json').write_text(json.dumps(rows,indent=2)+'\n')
for p in sorted(Path('src').rglob('*.nim')):
    subprocess.run(['nim','doc','--hints:off','--path:src','--outdir:'+str(work),p],check=True)
assert all(r.get('run')==0 for r in rows)
