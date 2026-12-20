#!/usr/bin/env python3
import json,pathlib,re,subprocess
root=pathlib.Path(__file__).resolve().parents[1]
src=sorted((root/"src").rglob("*.nim"))
tests=sorted((root/"tests").rglob("*.nim"))
docs=sorted([*root.glob("*.md"),*(root/"docs").rglob("*.md")])
def lines(files): return sum(len(p.read_text().splitlines()) for p in files)
public=[]; names=set()
excluded={"rendererPtr","windowPtr","surfacePtr","adoptSurface","belongsTo","beginAccess","endAccess"}
for p in src:
    if p.name=="native.nim":continue
    source_lines=p.read_text().splitlines()
    for line_number,line in enumerate(source_lines):
        m=re.match(r"^(proc|func|template|iterator)\s+(`[^`]+`|\w+)\*",line)
        if not m:continue
        name=m.group(2).strip("`")
        if p.name=="core.nim" and name not in {"initialize","shutdown","backendVersion"}:continue
        if p.name=="display.nim" and (name in excluded or "TextureObj" in line):continue
        if p.name=="draw.nim" and name=="polygon" and not line.rstrip().endswith("="):continue
        # Gather multiline parameter lists and remove the implementation.
        declaration=""
        depth=0
        quoted=False
        finished=False
        for part in source_lines[line_number:]:
            for ch in part.strip():
                if ch=="`": quoted=not quoted
                if not quoted:
                    if ch in "([{": depth+=1
                    elif ch in ")]}": depth-=1
                    elif ch=="=" and depth==0:
                        finished=True
                        break
                declaration+=ch
            if finished or depth==0: break
            declaration+=" "
        public.append({"module":str(p.relative_to(root)),"name":name,"signature":declaration.strip()})
        names.add(name)
tracked=subprocess.check_output(["git","ls-files","-z"],cwd=root).decode().split("\0")
tracked=[root/p for p in tracked if p and (root/p).is_file()]
all_files=subprocess.check_output(["git","ls-files","--cached","--others","--exclude-standard","-z"],cwd=root).decode().split("\0")
all_files=[root/p for p in set(all_files) if p and (root/p).is_file()]
project_nim=[p for folder in ["src","tests","examples","benchmarks","tools"] for p in (root/folder).rglob("*.nim")]
result={"project_nim_lines_excluding_audit":lines(project_nim),
 "project_nim_files_excluding_audit":len(project_nim),
 "visible_worktree_bytes":sum(p.stat().st_size for p in all_files),
 "source_nim_files":len(src),"source_nim_lines":lines(src),
 "test_nim_files":len(tests),"test_nim_lines":lines(tests),
 "documentation_files":len(docs),"documentation_lines":lines(docs),
 "public_callable_declarations":len(public),"distinct_callable_names":len(names),
 "tracked_worktree_bytes":sum(p.stat().st_size for p in tracked),
 "source_files":{str(p.relative_to(root)):len(p.read_text().splitlines()) for p in src},
 "public_api":public}
(root/"audit/raw/inventory.json").write_text(json.dumps(result,indent=2)+"\n")
print(json.dumps({k:v for k,v in result.items() if k not in {"public_api","source_files"}},indent=2))

reference=["# Public callable signatures", "",
           "Generated from the exported source declarations. Overloads are listed separately. See the module source for behavior and the API audit for ownership.", ""]
previous=None
for item in public:
    if item["module"]!=previous:
        previous=item["module"]
        reference.extend(["## "+previous, ""])
    reference.append("- `"+item["signature"]+"`")
(root/"audit/PUBLIC_API.md").write_text("\n".join(reference)+"\n")
