"""Refresh the bundled PourFX from a release of https://github.com/crajjjj/PourFX.

    python tools/update_pourfx.py <PourFX-x.y.z.zip>

The folder PourFX is an exact copy of that zip: never edit it, change PourFX itself.
Then name the version in fomod/ModuleConfig.xml and readme.txt.
"""
import pathlib
import shutil
import sys
import zipfile

TARGET = pathlib.Path(__file__).resolve().parent.parent / "PourFX"

if len(sys.argv) != 2:
    sys.exit(__doc__)
with zipfile.ZipFile(sys.argv[1]) as release:
    names = [n for n in release.namelist() if not n.endswith("/")]
    if release.testzip() or "SKSE/Plugins/PourFX.dll" not in names or "SKSE/Plugins/PourFX-LICENSE.txt" not in names:
        sys.exit("not a PourFX release")
    if TARGET.exists():
        if not (TARGET / "SKSE" / "Plugins" / "PourFX.dll").is_file():
            sys.exit(f"{TARGET} is not the bundled PourFX")
        shutil.rmtree(TARGET)
    release.extractall(TARGET, names)
print(f"{len(names)} files in {TARGET}")
