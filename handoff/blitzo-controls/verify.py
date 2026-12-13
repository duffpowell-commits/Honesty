import bpy
from pathlib import Path
from mathutils import Vector
base=Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(base/'Blitzo-controls-v1.glb'))
arm=next(a for a in bpy.data.objects if a.type=='ARMATURE')
print('Bones',len(arm.data.bones),'Actions',list(bpy.data.actions.keys()))
arm.data.pose_position='REST'
ks={k.name:k for m in bpy.data.meshes if m.shape_keys for k in m.shape_keys.key_blocks if k.name!='Basis'}
print(ks.keys());assert len(ks)==6
s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=3;s.cycles.use_denoising=False
s.render.resolution_x=520;s.render.resolution_y=400;s.render.resolution_percentage=100
s.world=bpy.data.worlds.new('Studio');s.world.color=(.25,.25,.25)
for pos,power in [((2,-4,4),420),((-3,-2,2),280)]:
 bpy.ops.object.light_add(type='AREA',location=pos);l=bpy.context.object;l.data.energy=power;l.data.size=4;l.rotation_euler=(-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add();cam=bpy.context.object;s.camera=cam;cam.data.type='ORTHO'
for name,amt in [('open',0),('mid',.55),('closed',1),('paw-open',0),('paw-closed',1),('angle',1)]:
 for k in ks.values():k.value=amt
 paw='paw' in name
 center=Vector((.38,-.20,-.115) if paw else (0,-.265,.628));cam.data.ortho_scale=.38 if paw else .436
 cam.location=center+Vector((2 if paw else (1.25 if name=='angle' else 0),-1 if paw else -3,0));cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
 s.render.filepath=str(base/(name+'.png'));bpy.ops.render.render(write_still=True)
