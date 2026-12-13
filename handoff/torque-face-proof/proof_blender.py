import bpy,os,math
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath('Torque-35k-closeup-test.glb'))
S=bpy.context.scene
arm=next(a for a in bpy.data.objects if a.type=='ARMATURE');arm.data.pose_position='REST'
mesh=next(m for m in bpy.data.objects if m.type=='MESH' and m.data.shape_keys)
keys=mesh.data.shape_keys
print('keys',keys.key_blocks.keys(),'bones',len(arm.data.bones),'acts',bpy.data.actions.keys())
assert len(arm.data.bones)==25
assert len(keys.key_blocks)==7
keys.animation_data_clear()
keys.animation_data_create()
keys.animation_data.action=next(a for a in bpy.data.actions if a.name.startswith('Torque_ControlProof'))
for frame in [0,12,20,35,48]:
 S.frame_set(frame);print('control data',frame,[round(k.value,3) for k in keys.key_blocks])
keys.animation_data_clear()
for m in mesh.data.materials:
 nt=m.node_tree;out=next(i for i in nt.nodes if i.type=='OUTPUT_MATERIAL');bs=next(i for i in nt.nodes if i.type=='BSDF_PRINCIPLED')
 link=bs.inputs['Base Color'].links[0].from_socket
 em=nt.nodes.new('ShaderNodeEmission');nt.links.new(link,em.inputs[0]);nt.links.new(em.outputs[0],out.inputs[0])
S.render.engine='CYCLES';S.cycles.samples=2;S.cycles.use_denoising=False
S.render.resolution_percentage=100;S.render.resolution_x=S.render.resolution_y=420
S.view_settings.view_transform='Standard'
S.world=bpy.data.worlds.new('world');S.world.color=(.22,.22,.22)
bpy.ops.object.camera_add();cam=bpy.context.object;S.camera=cam;cam.data.type='ORTHO'
def shot(label,vals,ctr=(.062,-.196,.68),size=.315,angle=0):
 for k,v in zip(list(keys.key_blocks)[1:],vals):k.value=v
 cam.data.ortho_scale=size;cam.location=Vector(ctr)+Vector((math.sin(angle),-math.cos(angle),0))*2
 cam.rotation_euler=(Vector(ctr)-cam.location).to_track_quat('-Z','Y').to_euler()
 S.render.filepath=os.path.abspath(label+'.png');bpy.ops.render.render(write_still=True)
shot('neutral',[0]*6);shot('half',[.5]*6);shot('full',[1]*6);shot('side',[1]*6,angle=.32)
for side,xx in [('L',.45),('R',-.36)]:
 for val in [0,1]:shot('curl'+side+str(val),[0,0,0,0,val,val],(xx,-.14,-.095),.25)
