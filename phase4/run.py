"""Run an existing measurement without replacing historical results."""
from pathlib import Path
import sys
root = Path(__file__).resolve().parents[1]
script = root / "phase3" / (sys.argv.pop(1) + ".py")
code = script.read_text().replace("phase3/raw/", "phase4/raw/")
exec(compile(code, str(script), "exec"), {"__file__":str(script), "__name__":"__main__"})
