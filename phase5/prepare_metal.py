"""Adapt SDL_shadercross MSL output for Fig's compute buffer length checks.

Run after shadercross has translated each phase3/shaders/*.spv to a .msl
sibling. The driver does not supply SPIRV-Cross's buffer-size table, so
reserve a compute uniform for it and shift subsequent storage bindings.
"""
import argparse
import json
import pathlib
import re
import subprocess
import shutil

root = pathlib.Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument("--translate", action="store_true",
                    help="Regenerate MSL using the SDL_shadercross CLI first")
args = parser.parse_args()
if args.translate:
    for source in sorted((root / "phase3/shaders").glob("*.spv")):
        subprocess.run(["shadercross", str(source), "-s", "SPIRV", "-d", "MSL",
                        "-o", str(source.with_suffix(".msl"))], check=True)

for source in sorted((root / "phase3/shaders").glob("*.comp.spv")):
    target = source.with_suffix(".msl")
    text = target.read_text()
    if "spvBufferSizeConstants" not in text or text.startswith("// fig-size-uniform "):
        continue
    reflection = json.loads(subprocess.check_output(
        ["spirv-cross", str(source), "--reflect"], text=True))
    uniforms = len(reflection.get("ubos", []))
    if uniforms >= 4:
        raise ValueError(f"Too many uniforms in {source}")
    def remap(match):
        index = int(match.group(1))
        if index == 25:
            return f"[[buffer({uniforms})]]"
        return f"[[buffer({index + 1 if index >= uniforms else index})]]"
    text = re.sub(r"\[\[buffer\((\d+)\)\]\]", remap, text)
    target.write_text(f"// fig-size-uniform {uniforms}\n" + text)

# Normalize whitespace in generated MSL for stable, reviewable diffs.
for target in (root / "phase3/shaders").glob("*.msl"):
    text = target.read_text()
    target.write_text("\n".join(line.rstrip() for line in text.splitlines()).rstrip() + "\n")

for name in ("fullscreen.vert.msl", "effects.frag.msl"):
    shutil.copy2(root / "phase3/shaders" / name, root / "src/fig/shader_assets" / name)
