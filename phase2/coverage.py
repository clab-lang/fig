#!/usr/bin/env python3
"""Map gcov's generated-C line records back to Nim source via --lineDir:on."""
import json,pathlib,subprocess,sys
root=pathlib.Path(__file__).resolve().parents[1]
cache=pathlib.Path(sys.argv[1]).resolve()
mapped={}
for note in cache.glob("*.gcno"):
    p=subprocess.run(["gcov","-j","-t",str(note)],capture_output=True,text=True)
    if p.returncode:continue
    try:data=json.loads(p.stdout)
    except ValueError:continue
    for f in data["files"]:
        path=pathlib.Path(f["file"]).resolve()
        if not path.is_relative_to(root/"src") or "vendor" in path.parts:continue
        name=str(path.relative_to(root))
        rows=mapped.setdefault(name,{})
        for l in f["lines"]:
            num=l["line_number"];rows[num]=rows.get(num,0)+l["count"]
result={name:{"mapped_lines":len(lines),"covered_lines":sum(v>0 for v in lines.values()),
              "lines":lines} for name,lines in sorted(mapped.items())}
(pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else root/"phase2/raw/coverage.json").write_text(json.dumps(result,indent=2)+"\n")
for name,r in result.items():print(name,r["covered_lines"],"/",r["mapped_lines"])
for label,subset in [("NIM",[v for k,v in result.items() if k.endswith(".nim")]),
                     ("C/H",[v for k,v in result.items() if k.endswith((".c",".h"))])]:
    print(label,sum(r["covered_lines"] for r in subset),"/",sum(r["mapped_lines"] for r in subset))
