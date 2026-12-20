"""Compile GLSL fixtures with glslangValidator and validate with SPIRV-Tools."""
import pathlib, shutil, subprocess
root = pathlib.Path(__file__).resolve().parents[1]
directory = root / "phase3/shaders"
for pattern in ("*.comp","*.vert","*.frag"):
    for source in sorted(directory.glob(pattern)):
        target = source.with_suffix(source.suffix + ".spv")
        subprocess.run(["glslangValidator","-V","--target-env","vulkan1.0",str(source),"-o",str(target)],check=True)
        subprocess.run(["spirv-val","--target-env","vulkan1.0",str(target)],check=True)
for name in ("fullscreen.vert.spv","effects.frag.spv"):
    shutil.copy2(directory/name,root/"src/fig/shader_assets"/name)
