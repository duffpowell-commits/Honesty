"""Re-bake tangent normals + AO from the source (cut-in) mesh onto a simplified LOD that keeps the source
UVs. Writes NORMAL.png and AO.png at TEX size; texels the LOD's triangles don't cover keep alpha 0 so
the patch step can fall back to the source map there.
usage: bake_lod.py SOURCE.glb LOD.glb TEX CAGE OUTDIR"""
import bpy, sys, os
import numpy as np
src, lod, tex, cage, outdir = sys.argv[1], sys.argv[2], int(sys.argv[3]), float(sys.argv[4]), sys.argv[5]
bpy.ops.wm.read_factory_settings(use_empty=True)

def load(p, tag):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=p)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.type == 'ARMATURE': o.data.pose_position = 'REST'
    meshes = [o for o in new if o.type == 'MESH']
    return max(meshes, key=lambda o: len(o.data.polygons))

high = load(src, 'high'); low = load(lod, 'low')
low.data.materials[0] = low.data.materials[0].copy()   # don't touch the source's material
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
bk = sc.render.bake
bk.use_selected_to_active = True; bk.cage_extrusion = cage; bk.max_ray_distance = cage * 4; bk.margin = 4
nt = low.data.materials[0].node_tree

def bake(kind, samples, **kw):
    img = bpy.data.images.new(kind, tex, tex, alpha=True)
    img.pixels[:] = np.zeros(tex * tex * 4, np.float32)
    img.colorspace_settings.name = 'Non-Color'
    n = nt.nodes.new('ShaderNodeTexImage'); n.image = img
    for x in nt.nodes: x.select = False
    n.select = True; nt.nodes.active = n
    sc.cycles.samples = samples
    bpy.ops.object.select_all(action='DESELECT')
    high.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active = low
    bpy.ops.object.bake(type=kind, **kw)
    a = np.array(img.pixels[:], np.float32).reshape(tex, tex, 4)[::-1]   # top row first, like a PNG
    from PIL import Image
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA').save(os.path.join(outdir, kind + '.png'))

bake('NORMAL', 1, normal_space='TANGENT')
bake('AO', 48)
print('BAKED', outdir)
