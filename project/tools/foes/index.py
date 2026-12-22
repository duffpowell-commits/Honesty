"""python3 index.py <built dir> <project/foes>: copies built enemies in and writes foes/table.gd from what is there."""
import sys, os, json, shutil, glob
src, dst = sys.argv[1:3]
for f in glob.glob(src+"/*.json"):
    i = os.path.basename(f)[:-5]
    for e in ("glb", "webp", "json"): shutil.copyfile(f"{src}/{i}.{e}", f"{dst}/{i}.{e}")
rows = {os.path.basename(f)[:-5]: json.load(open(f)) for f in sorted(glob.glob(dst+"/*.json"))}
with open(dst+"/table.gd", "w") as o:
    o.write("extends Object\n## Written by tools/foes/index.py: each enemy's height and where its eyes are, in metres.\n## tall: how high a boss stands in a fight (the rest are Foe.SIZE times life). Any taller and its head is behind the name plates.\n## whole: the picture of a model used as it is (the \"whole\" mesh), when an enemy is built round one.\nconst FOES := {\n"+"".join('\t"%s": {"h": %.2f, "face": %.2f%s%s},\n' % (k, v["h"], v["face"], ', "tall": %.2f' % v["tall"] if "tall" in v else "", ', "whole": "%s"' % v["whole"] if "whole" in v else "") for k, v in rows.items())+"}\n")
print("table:", len(rows), "enemies")
