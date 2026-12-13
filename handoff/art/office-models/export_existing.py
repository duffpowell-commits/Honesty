"""Blender 4.3 offline export of the five existing office masters. Never writes a .blend."""
from pathlib import Path
import sys
import json
import struct
import bpy

def export(folder, key, subset=None):
    # Reload for each export so that the editable objects are never joined in the master.
    source = folder / (('walnut-bookcase' if subset else key) + '.blend')
    bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False)
    root = bpy.data.objects[subset or key]
    if subset:
        root.location.x = 0
    bpy.context.view_layer.update()
    by_parent = {}
    shared = {}
    for ob in root.children_recursive:
        if ob.type != 'MESH':
            continue
        if ob.data.users > 1:
            ob.data = ob.data.copy()
        mesh = ob.data
        assert len(mesh.materials) == 1
        old = mesh.materials[0]
        tex = next((n.image for n in old.node_tree.nodes if n.type == 'TEX_IMAGE'), None)
        metal = old.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value
        layer = tex.name if tex else ('Metal' if metal > .18 else 'Matte')
        if layer not in shared:
            mat = bpy.data.materials.new(layer)
            mat.use_nodes = True
            mat.use_backface_culling = True
            shader = mat.node_tree.nodes['Principled BSDF']
            shader.inputs['Base Color'].default_value = (1, 1, 1, 1)
            shader.inputs['Roughness'].default_value = .62 if layer == 'Matte' else .44
            shader.inputs['Metallic'].default_value = .42 if layer == 'Metal' else 0
            if tex:
                node = mat.node_tree.nodes.new('ShaderNodeTexImage')
                node.image = tex
                mat.node_tree.links.new(node.outputs['Color'], shader.inputs['Base Color'])
            shared[layer] = mat
        colors = mesh.color_attributes.new(name='Pigment', type='FLOAT_COLOR', domain='POINT')
        # Match the compatibility renderer's vertex tint to the master under the stage lights.
        rgb = [v ** .55 for v in old.diffuse_color[:3]]
        # The stage has two shadowless suns. Bake the cupboard's interior shade into its copy.
        if ob.parent.name in ('Practice skeleton', 'Dummy head', 'Hanging suit', 'Maple hanger', 'Demonstration stand') or (key == 'torque-oak-closet' and ob.name == 'Back'):
            rgb = [v * .69 for v in rgb]
        for item in colors.data:
            item.color = (*rgb, 1.)
        mesh.materials[0] = shared[layer]
        by_parent.setdefault(ob.parent, []).append(ob)
    for parent, parts in by_parent.items():
        bpy.ops.object.select_all(action='DESELECT')
        for part in parts:
            part.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        if len(parts) > 1:
            bpy.ops.object.join()
        parts[0].name = parent.name + ' geometry'
    bpy.ops.object.select_all(action='DESELECT')
    for ob in [root, *root.children_recursive]:
        ob.select_set(True)
    path = destination / (key + '.glb')
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', use_selection=True,
        export_yup=True, export_animations=False, export_cameras=False, export_lights=False,
        export_vertex_color='ACTIVE', export_texcoords=True)
    data = path.read_bytes()
    gl = json.loads(data[20:20+struct.unpack('<I', data[12:16])[0]])
    primitives = [p for mesh in gl['meshes'] for p in mesh['primitives']]
    assert all('COLOR_0' in p['attributes'] for p in primitives)
    assert not any(gl.get(k) for k in ['animations', 'skins', 'cameras'])
    print('PACK', path.name, len(data),
          sum(gl['accessors'][p['indices']]['count']//3 for p in primitives),
          len(gl['meshes']), len(primitives), flush=True)

if __name__ == '__main__':
    masters, destination = [Path(p).resolve() for p in sys.argv[sys.argv.index('--')+1:]]
    destination.mkdir(parents=True, exist_ok=True)
    for key in ['blitzo-writing-desk', 'vig-recliner', 'torque-oak-closet', 'draper-filing-cabinet']:
        export(masters, key)
    for key, group in [('walnut-bookcase', 'Carcass'), ('draper-archives', 'Archives'), ('vig-ledgers', 'Ledgers')]:
        export(masters, key, group)
