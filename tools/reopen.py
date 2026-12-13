import bpy
arm=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
assert len(arm.data.bones)==25
mesh=next(o for o in bpy.context.scene.objects if o.type=="MESH" and o.data.shape_keys)
print('bones',len(arm.data.bones),'shapes',list(mesh.data.shape_keys.key_blocks.keys()))
for image in bpy.data.images:
 if image.type!='RENDER_RESULT':
  assert image.packed_file
  print("Packed",image.name)
