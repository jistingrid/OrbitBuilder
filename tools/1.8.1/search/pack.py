"""Pack the changed search classes and mod.json as OrbitBuilder's search.zip mod."""
import glob, os, zipfile
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, "..", "..", "..", "games", "1.8.1", "mods", "search.zip")
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in [os.path.join(here, "mod.json")] + sorted(glob.glob(os.path.join(here, "src", "*.as"))): z.write(f, os.path.basename(f))
print(os.path.normpath(out))
