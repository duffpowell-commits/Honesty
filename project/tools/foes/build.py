"""python3 build.py <outdir> [--size 1024] [--spp 48] [--quick] id [id ...]   Builds enemies: <outdir>/<id>.glb and .webp."""
import sys, os, time, json, argparse
import kit; from kit import *
import art, mobs, bosses, villains
def pics(fn):
    """Draws the pictures a design asks for the moment it asks."""
    real = L.img
    def want(n, glow=0.0):
        p = f"{L.DEC}/{n}.png"
        if n not in done: art.draw([n], L.DEC); done.add(n)
        return real(n, glow)
    for m in (kit, mobs, bosses, villains): m.img = want
done = set()
ap = argparse.ArgumentParser(); ap.add_argument("out"); ap.add_argument("ids", nargs="+"); ap.add_argument("--size", type=int, default=0); ap.add_argument("--spp", type=int, default=40); ap.add_argument("--quick", action="store_true"); a = ap.parse_args()
os.makedirs(a.out, exist_ok=True); pics(None); ALL = {}
for m in (mobs, bosses, villains): ALL.update(m.FOES)
for i in (list(ALL) if a.ids == ["all"] else a.ids):
    t = time.time(); start(); ALL[i](); size = a.size or META.get("size", 1024); o = finish(); unfold(o, META.get("boost", 1.7), 3.0/size); n, tr = write_glb(o, f"{a.out}/{i}.glb")
    if a.quick: tone(bake_foe(o, 512, 12), f"{a.out}/{i}.webp")
    else: tone(bake_foe(o, size, a.spp), f"{a.out}/{i}.webp")
    json.dump({"h": META["h"], "face": META.get("face", META["h"]*.85), "tris": tr, "verts": n, "bones": len(bones), **({"tall": META["tall"]} if "tall" in META else {}), **({"whole": META["whole"]} if "whole" in META else {})}, open(f"{a.out}/{i}.json", "w"))
    print("FOE %-16s %6d tris %6d verts %2d bones  %.0fs" % (i, tr, n, len(bones), time.time()-t), flush=True)
