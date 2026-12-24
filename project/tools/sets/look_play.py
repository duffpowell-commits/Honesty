"""python look_play.py <out.png prefix> <thing...>: each thing alone, path traced, from the front and a little above."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import play; from setlib import *
play.build(); sc = bpy.context.scene; print("tris", {g: sum(tris(o) for o in v) for g, v in groups.items()}, sum(tris(o) for v in groups.values() for o in v))
c = bpy.data.cameras.new("c"); o = bpy.data.objects.new("c", c); sc.collection.objects.link(o); sc.camera = o
V = {"cab": (1.0, .6, 3.0), "printer": (1.9, 1.35, 2.6), "table": (.8, .75, 2.4), "slate": (1.6, 1.45, 4.4), "tray": (1.2, .4, 2.6), "mark": (.4, 0, 1.6), "drawer1": (.6, 0, 1.7)}
for n in sys.argv[2:]:
    dx, y, d = V.get(n, (.2, .02, .75)); p = Vector(play.SPOT[n]); o.location = CONV @ (p+Vector((dx, y+d*.42, d))); o.rotation_euler = ((CONV @ (p+Vector((0, y, 0))))-o.location).to_track_quat('-Z', 'Y').to_euler(); c.angle = math.radians(42)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 20; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3; sc.render.resolution_x = sc.render.resolution_y = 420; sc.view_settings.view_transform = 'Standard'; sc.render.filepath = f"{sys.argv[1]}_{n}.png"; bpy.ops.render.render(write_still=True)
