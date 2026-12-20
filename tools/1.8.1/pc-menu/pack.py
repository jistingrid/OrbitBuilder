"""Pack the compiled menu, its source and mod.json as OrbitBuilder's pc-menu.zip mod."""
import os, zipfile
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, "..", "..", "..", "games", "1.8.1", "mods", "pc-menu.zip")
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in ("mod.json", "src/PcMenu.as", "build/pc-menu.swf"): z.write(os.path.join(here, f), os.path.basename(f))
print(os.path.normpath(out))
