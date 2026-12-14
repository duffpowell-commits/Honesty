import bpy,numpy as np,os,math,hashlib
from pathlib import Path
assert hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()=='72edb5f561a151a40f7fa779c885564f2504be593696ea5d2742f80550a5392b'
O=bpy.data.objects;scene=bpy.context.scene;scene.frame_set(0)
m=O['blitzo_controls_Mesh_0_001'];l=O['BlitzoLids'];r=O['Blitzo_ActualRig']
# Ease the local reaction curves only. Preserve the two independent blink accents.
for ob in [m,l]:
 data=ob.data.shape_keys.animation_data
 data.action=data.action.copy()
 for curve in data.action.fcurves:
  name=curve.data_path.split('"')[1]
  if name not in ['AlertRest','WryCorner','LookLeft','LookRight','QuestionBrow','Caught','EyeLidLeftClosed']:continue
  old=np.array([curve.evaluate(i) for i in range(176)])
  for kp in curve.keyframe_points:
   n=round(kp.co.x)
   if name=='EyeLidLeftClosed' and n>=63:continue
   sigma=1.9 if 'Look' in name else 3.3 if n<90 else 2.1
   if name=='EyeLidLeftClosed':sigma=2.3
   i=np.arange(176)
   weights=np.exp(-.5*((i-n)/sigma)**2)
   if n<63:weights[i>=63]=0
   val=old.dot(weights)/sum(weights)
   kp.co.y=round(val,6)
   kp.interpolation='LINEAR'
  curve.update()
def smooth(t):
 t=np.clip(t,0,1);return t*t*(3-2*t)
# Compact the tongue and lift the existing lower jaw inside the closed lip.
v=np.array([a.co[:] for a in m.data.vertices]);x,y,h=(v*[1000,-1000,1000]).T
a=abs(x-2)
w=smooth((566-h)/51)*smooth((h-466)/42)*smooth((y-186)/80)*smooth((53-a)/27)
q=v.copy()
q[:,2]+=.018*w
q[:,1]+=.014*w*smooth((y-247)/40)
key=m.shape_key_add(name='TongueTuck',from_mix=False)
key.data.foreach_set('co',q.astype('f').ravel())
# Small curved chin return on the head. Folded inside when the seal is off.
profile=[(17,-11,0),(9,-5,0),(5,-4,0),(2,0,0),(0,0,0),(-1.5,.2,0),(-2.5,.3,1),(-3.6,.5,2),(-6,.6,3),(-10,-1,4),(-15,-5,5),(-19,-11,6),(-23,-22,7),(-28,-48,7),(-29,-69,7)]
colors=[(.025,.005,.005),(.53,.36,.32),(.94,.84,.82),(1,.94,.90),(1,.95,.94),(1,.92,.88),(.98,.89,.86),(.91,.83,.76)]
verts=[];faces=[];colors_v=[]
for i,p in enumerate(np.linspace(-1,1,61)):
 x=3+60*p;t=abs(p)
 H=556+np.interp(t,[0,.2,.4,.6,.72,.8,.9,1],[0,2,3.9,10,15,21,29,37])-3.6*p*t-3*max(p,0)**1.8
 Y=311-53*t**2-17*t**9+1.6*p+3.5*max(p,0)**2
 for j,(z,y,c) in enumerate(profile):
  scale=1-.60*t**2 if z<0 else 1
  verts.append((x+8*p**5*min(1,max(0,z/12)),-(Y+y*scale),H+z*scale+(.28*math.sin(61*p)+.24*math.sin(103*p))*max(0,min(1,-z/10))))
  colors_v.append((*(np.array(colors[c])*(1-.065*math.sin(i*29+j*1.91)**2)),1))
  if i and j:
   b=len(verts)-1;a=b-len(profile)
   faces.extend([(a-1,b,a),(a-1,b-1,b)])
verts=np.array(verts)*.001
hidden=verts.copy();hidden[:,1]=-.202+(hidden[:,1]+.27)*.09;hidden[:,2]=.597+(hidden[:,2]-.55)*.09;hidden[:,0]*=.09
me=bpy.data.meshes.new('LowerLip');me.from_pydata(hidden,[],[t[::-1] for t in faces]);me.update()
lip=bpy.data.objects.new('LowerLip',me);scene.collection.objects.link(lip)
lip.parent=r;lip.matrix_world=m.matrix_world.copy()
lip.vertex_groups.new(name='Head').add(list(range(len(verts))),1,'REPLACE')
lip.modifiers.new('Head attachment','ARMATURE').object=r
for p in me.polygons:p.use_smooth=True
mat=bpy.data.materials.new('Chin fur and lip edge');mat.use_nodes=True
bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=1;bs.inputs['Specular IOR Level'].default_value=0
col=me.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='POINT')
col.data.foreach_set('color',np.array(colors_v,'f').ravel())
node=mat.node_tree.nodes.new('ShaderNodeVertexColor');node.layer_name='Color'
mat.node_tree.links.new(node.outputs[0],bs.inputs['Base Color']);me.materials.append(mat)
lip.shape_key_add(name='Basis');seal=lip.shape_key_add(name='LipSeal',from_mix=False)
seal.data.foreach_set('co',verts.astype('f').ravel())
for k in [key,seal]:
 k.value=1
 for n in [0,175]:k.keyframe_insert('value',frame=n)
scene.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Smirk.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('Smirk.glb'),export_animation_mode='ACTIVE_ACTIONS',export_force_sampling=True,export_optimize_animation_size=False,export_morph_normal=False)
