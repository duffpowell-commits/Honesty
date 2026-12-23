"""python bake.py <module> <outdir> <samples> [scale]: builds a set, bakes its light into one or two textures, writes the GLB.
A module gives build(), SETS = {texture: (size, [groups], boost)} and optionally PIVOT and DENS(material name)."""
import sys, os, importlib, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import setlib as L; from setlib import *
m = importlib.import_module(sys.argv[1]); out = sys.argv[2]; spp = int(sys.argv[3]); k = float(sys.argv[4]) if len(sys.argv) > 4 else 1; os.makedirs(out, exist_ok=True)
t = time.time(); m.build(); O = {g: join(g) for g in list(groups)}
for tex, (size, gs, boost) in m.SETS.items(): unwrap([O[g] for g in gs], boost, getattr(m, "DENS", lambda n: 1.0), 3.0/(size*k))
print("BUILT %.0fs" % (time.time()-t), {g: tris(o) for g, o in O.items()}, "total", sum(tris(o) for o in O.values()), flush=True)
only = os.environ.get("ONLY")
for tex, (size, gs, boost) in m.SETS.items():
    if (only and tex != only) or os.environ.get("NOBAKE"): continue
    t = time.time(); bake([O[g] for g in gs], tex, int(size*k), spp, out); print("BAKED", tex, "%.0fs" % (time.time()-t), flush=True)
for g, p in getattr(m, "PIVOT", {}).items():
    if g in O: q = CONV @ Vector(p); O[g].data.transform(Matrix.Translation(-q)); O[g].location = q
if not only or os.environ.get("GLB"): export(list(O.values()), f"{out}/{sys.argv[1]}.glb"); print("GLB", os.path.getsize(f"{out}/{sys.argv[1]}.glb"))
