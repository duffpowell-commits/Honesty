import bpy,numpy as np,hashlib
from pathlib import Path
def snapshot():
 O=bpy.data.objects
 result={}
 for i in bpy.data.images:result[i.name]=hashlib.sha256(i.packed_file.data).hexdigest()
 for name in ['blitzo_controls_Mesh_0_001','BlitzoLids']:
  mesh=O[name].data
  for key in mesh.shape_keys.key_blocks:
   result[(name,key.name)]=hashlib.sha256(np.array([v.co[:] for v in key.data]).tobytes()).hexdigest()
 for n in range(176):
  bpy.context.scene.frame_set(n)
  result[n]=([tuple(row) for b in O['Blitzo_ActualRig'].pose.bones for row in b.matrix],[tuple(row) for row in O['StampProp'].matrix_world],[k.value for k in O['blitzo_controls_Mesh_0_001'].data.shape_keys.key_blocks[:10]])
 return result
src=snapshot()
bpy.ops.wm.open_mainfile(filepath=str(Path('Smirk.blend').resolve()))
out=snapshot()
assert all(src[i]==out[i] for i in src)
print('PASS source images, original morph coordinates, rig matrices, jaw, paws and stamp across 176 frames')
O=bpy.data.objects;m=O['blitzo_controls_Mesh_0_001'];l=O['BlitzoLids']
v=np.array([x.co[:] for x in m.data.vertices]);keys=list(m.data.shape_keys.key_blocks)[10:]
delta=np.array([np.array([q.co[:] for q in a.data])-v for a in keys])
f=np.array([p.vertices[:] for p in m.data.polygons])
f=f[(np.abs(delta).max(axis=(0,2))>1.e-7)[f].any(1)]
def normal(p):
 a,b,c=p[f].transpose(1,0,2);return np.cross(b-a,c-a)
srcn=normal(v);mag=np.linalg.norm(srcn,axis=1)
states=[];dots=[]
for n in range(176):
 bpy.context.scene.frame_set(n)
 vals=[k.value for k in keys]
 states.append(vals+[k.value for k in list(l.data.shape_keys.key_blocks)[1:]])
 nn=normal(v+np.einsum('i,ijk->jk',vals,delta))
 dots.append(np.min((nn*srcn).sum(1)[mag>1.e-10]/mag[mag>1.e-10]**2))
 if n in [0,23,38,69,90,102,108,151,175]:print(n,dict(zip([k.name for k in keys],np.round(vals,2).tolist())))
print('Min signed area ratio for affected face triangles',min(dots))
assert min(dots)>0
assert states[0]==states[90]==states[151]==states[175]
print('PASS face baseline returns at 90,151,175')
