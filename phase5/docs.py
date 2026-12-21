"""Compile and run standalone Nim blocks on macOS with a shared build cache."""
from pathlib import Path
import json
import os
import re
import shlex
import subprocess

root = Path(__file__).resolve().parents[1]
os.chdir(root)
work = root / ".build/macos-docs"
work.mkdir(parents=True, exist_ok=True)
shim = work / "smoke.dylib"
flags = shlex.split(subprocess.check_output(
    ["pkg-config", "--cflags", "--libs", "sdl3"], text=True))
subprocess.run(["clang", "-dynamiclib", "phase5/smoke_events.c", *flags,
                "-o", str(shim)], check=True)
env = dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_AUDIODRIVER="dummy",
           DYLD_INSERT_LIBRARIES=str(shim))
paths = sorted(subprocess.check_output(
    ["git", "ls-files", "--cached", "--others", "--exclude-standard", "*.md"],
    text=True).splitlines())
rows = []
for path in paths:
    for index, match in enumerate(re.finditer(
            r"^(?:```|~~~)nim\n(.*?)^(?:```|~~~)", Path(path).read_text(), re.M | re.S), 1):
        source = work / "lesson.nim"
        source.write_text(match[1])
        run_env = env
        if any(token in match[1] for token in ("initGpu(", "gpuGame(", "withGpu(")):
            run_env = dict(env, SDL_VIDEODRIVER="cocoa")
        row = dict(document=path, block=index)
        try:
            for step, command in [
                ("compile", ["nim", "c", "--hints:off", "--path:src",
                             "--nimcache:" + str(work / "cache"), "--out:" + str(work / "lesson"), str(source)]),
                ("run", [str(work / "lesson")])]:
                p = subprocess.run(command, env=run_env if step == "run" else None,
                                   capture_output=True, text=True, timeout=90)
                row[step] = p.returncode
                if p.returncode:
                    row["error"] = (p.stdout + p.stderr)[-1500:]
                    break
        except subprocess.TimeoutExpired:
            row[step] = "timeout"
        rows.append(row)
        print(path, index, row.get("run"), flush=True)
(work / "results.json").write_text(json.dumps(rows, indent=2) + "\n")
if any(row.get("run") != 0 for row in rows):
    raise SystemExit(1)
