"""Build a visible app and sample its process during a stability run."""
from pathlib import Path
import argparse
import csv
import plistlib
import shutil
import subprocess
import time

parser = argparse.ArgumentParser()
parser.add_argument("output", type=Path)
parser.add_argument("--seconds", type=int, default=930)
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
out = args.output.resolve()
out.mkdir(parents=True, exist_ok=True)
build = root / ".build/desktop-validation"
build.mkdir(parents=True, exist_ok=True)
binary = build / "FigValidation"
subprocess.run(["nim", "c", "-d:release", "--path:src",
                "--out:" + str(binary), "phase5/desktop.nim"], cwd=root, check=True)
app = build / "Fig Validation.app/Contents"
(app / "MacOS").mkdir(parents=True, exist_ok=True)
shutil.copy2(binary, app / "MacOS/FigValidation")
with (app / "Info.plist").open("wb") as f:
    plistlib.dump(dict(CFBundleName="Fig Validation",
                       CFBundleIdentifier="org.fig.validation",
                       CFBundleExecutable="FigValidation",
                       CFBundlePackageType="APPL",
                       NSHighResolutionCapable=True), f)
with (out / "desktop.log").open("w") as log, (out / "process.csv").open("w") as data:
    writer = csv.writer(data)
    writer.writerow(["elapsed_s", "cpu_percent", "rss_kib"])
    process = subprocess.Popen([str(app / "MacOS/FigValidation"), str(args.seconds)],
                               cwd=root, stdout=log, stderr=subprocess.STDOUT)
    start = time.monotonic()
    try:
        while process.poll() is None:
            sample = subprocess.run(["ps", "-p", str(process.pid), "-o", "%cpu=,rss="],
                                    capture_output=True, text=True).stdout.split()
            if len(sample) == 2:
                writer.writerow([round(time.monotonic()-start, 3), *sample])
                data.flush()
            time.sleep(5)
    finally:
        if process.poll() is None:
            process.terminate()
    if process.returncode:
        raise SystemExit(process.returncode)
