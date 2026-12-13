import bpy
from pathlib import Path
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(Path('mini/torque.glb').resolve()),bone_heuristic='BLENDER',import_pack_images=True)
arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
assert len(arm.data.bones)==25
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.data.shape_keys)
keys=mesh.data.shape_keys
print('Shapes',list(keys.key_blocks.keys()))
assert len(keys.key_blocks)==11
for ob in [arm,mesh,keys]:
 if ob.animation_data:
  ob.animation_data.action=None
  for tr in ob.animation_data.nla_tracks:tr.mute=True
for action in bpy.data.actions:action.use_fake_user=True
for b in arm.pose.bones:b.matrix_basis.identity()
for k in keys.key_blocks:k.value=0.
for image in bpy.data.images:
 if image.type!='RENDER_RESULT':
  if not image.packed_file:image.pack()
  assert image.packed_file
for a in bpy.context.screen.areas:
 if a.type!='VIEW_3D':continue
 sp=a.spaces.active
 sp.shading.type='SOLID';sp.shading.color_type='TEXTURE'
 sp.overlay.show_relationship_lines=False;sp.overlay.show_extras=False;sp.overlay.show_cursor=False
 sp.overlay.show_floor=False;sp.overlay.show_axis_x=False;sp.overlay.show_axis_y=False
 v=sp.region_3d;v.view_distance=.65;v.view_location=(.42,-.145,-.077)
 v.view_rotation=Vector((.45,-1,.15)).to_track_quat('Z','Y')
 v.view_perspective='ORTHO'
bpy.ops.object.select_all(action='DESELECT')
mesh.select_set(True)
bpy.context.view_layer.objects.active=mesh
mesh.active_shape_key_index=8
bpy.ops.wm.save_as_mainfile(filepath=str(Path('Torque-paw.blend').resolve()),compress=True)
