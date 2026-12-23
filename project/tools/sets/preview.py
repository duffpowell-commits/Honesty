"""python preview.py <module> <out prefix> [shot...]: a quick path-traced look from the game's own cameras."""
import sys, os, importlib; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import setlib as L; from setlib import *
SHOT = {"settle_w": ((0, 4.3, 7.6), (0, .3, -2), 60, 844, 390), "settle_t": ((0, 3.8, 7.4), (0, -.3, -2), 64, 390, 844), "turn_w": ((-.6, 2.6, 6.1), (-.4, .5, -2.4), 56, 844, 390), "left": ((-3.2, 1.9, -1.0), (-4.6, 1.5, -6.4), 60, 844, 480), "mid": ((0, 1.9, -1.0), (0, 1.6, -6.4), 60, 844, 480), "right": ((3.4, 1.9, -1.0), (4.6, 1.5, -6.4), 60, 844, 480), "party": ((0, 2, -1.2), (0, 1.1, 2.6), 55, 844, 390), "party_t": ((0, 2, -1.2), (0, 1.1, 2.6), 55, 390, 844), "days": ((0, 2, 3.6), (0, 1, -2.6), 55, 844, 390), "blitz": ((-4.6, 1.8, -3.2), (-6.0, 1.6, -6.4), 60, 844, 480), "story_w": ((.3, 2.4, 7), (.3, 1.2, 0), 48, 844, 390), "story": ((.3, 2.4, 7), (.3, 1.2, 0), 48, 844, 390), "story_t": ((.3, 2.4, 7), (.3, 1.2, 0), 48, 390, 844), "p_office": ((.1, 2.5, 7.4), (.1, 1.1, -.4), 60, 844, 390), "p_battle": ((.45, 2.15, 6.3), (.45, 1.2, -.1), 58, 844, 390), "p_left": ((0, 1.7, 1.6), (-2.8, 1.2, -2), 60, 844, 480), "p_right": ((0, 1.7, 1.6), (2.4, 1.3, -2.4), 60, 844, 480)}
def shoot(n, path, spp=int(os.environ.get('SPP', 12)), k=float(os.environ.get('K', .7))):
    sc = bpy.context.scene; p, t, fov, w, h = SHOT[n]; c = bpy.data.cameras.get("c") or bpy.data.cameras.new("c"); o = bpy.data.objects.get("c") or bpy.data.objects.new("c", c)
    if o.name not in sc.collection.objects: sc.collection.objects.link(o)
    c.sensor_fit = 'HORIZONTAL'; c.angle = math.radians(fov); o.location = CONV @ Vector(p); o.rotation_euler = ((CONV @ Vector(t))-o.location).to_track_quat('-Z', 'Y').to_euler(); sc.camera = o
    sc.render.engine = 'CYCLES'; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3; sc.render.resolution_x, sc.render.resolution_y = int(w*k), int(h*k); sc.view_settings.view_transform = 'Standard'; sc.view_settings.exposure = float(os.environ.get('EXP', '1.1')); sc.render.filepath = path; bpy.ops.render.render(write_still=True)
if __name__ == "__main__":
    m = importlib.import_module(sys.argv[1]); m.build(); print("tris", {g: sum(tris(o) for o in v) for g, v in groups.items()}, "parts", sum(map(len, groups.values())))
    for s in sys.argv[3:]: shoot(s, f"{sys.argv[2]}_{s}.png")
