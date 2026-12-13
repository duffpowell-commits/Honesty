import bpy
from pathlib import Path
from mathutils import Vector
root=Path.cwd()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps=30
bpy.ops.import_scene.gltf(filepath=str(root/'Draper_Cane_Nod.glb'))
a=next(o for o in bpy.data.objects if o.type=='ARMATURE')
k=bpy.data.objects['Draper gold cane knob'];c=bpy.data.objects['Draper ornamental walking cane']
m=bpy.data.objects['Mesh_0']
print('readback',len(a.data.bones),[x.name for x in bpy.data.actions],k.parent_bone,c.parent_bone,len(m.data.polygons))
for f in [1,19,61]:
 bpy.context.scene.frame_set(f)
 print(f, (a.matrix_world@a.pose.bones['Head'].tail)[:],k.matrix_world.translation[:],min((c.matrix_world@v.co).z for v in c.data.vertices))
s=bpy.context.scene
s.render.engine='CYCLES';s.cycles.samples=5;s.cycles.use_denoising=False;s.render.resolution_x=480;s.render.resolution_y=680;s.render.resolution_percentage=100
s.world=bpy.data.worlds.new('studio');s.world.color=(.4,.4,.4)
for loc,strength in [((-2,-2,3),190),((2,0,1.8),70)]:
 bpy.ops.object.light_add(type='AREA',location=loc)
 o=bpy.context.object;o.data.energy=strength;o.data.size=3;o.rotation_euler=(Vector((0,0,.8))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(-1.6,-5,1.25))
cam=s.camera=bpy.context.object;cam.data.type='ORTHO';cam.data.ortho_scale=1.76;cam.rotation_euler=(Vector((0,0,.79))-cam.location).to_track_quat('-Z','Y').to_euler()
s.render.filepath=str(root/'proof.png');bpy.ops.render.render(write_still=True)
