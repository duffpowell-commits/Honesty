# Run in this directory from the exact pass1 blend, Blender 4.3.2
import bpy,hashlib,math,os
from mathutils import Vector as V,Matrix as M
from pathlib import Path
assert hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()=='3ed951e79a04d4bdd99f123a7c7c02215cf684f523232f8137d8975c40d12dd5'
O=bpy.data.objects
r=O['Blitzo_ActualRig']; m=O['blitzo_controls_Mesh_0_001']; s=O['StampProp']; k=m.data.shape_keys
scene=bpy.context.scene
scene.frame_set(54)
u,l,h=[r.pose.bones[x+'arm_r'] for x in ['upper','lower']]+[r.pose.bones['hand_r']]
ref=[b.matrix.copy() for b in (u,l,h)]
A=u.head.copy(); L=(l.head-A).length; B=(h.head-l.head).length
R=h.matrix@h.bone.matrix_local.inverted()
origin=V((-.24,-.47,1.045-.9515))
C=V((-5,-78,90))
pitch=M.Rotation(math.radians(7),3,'X')
def sm(x):
 t=max(0,min(1,x));return t*t*(3-2*t)
def sample(n,keys):
 for (a,x),(b,y) in zip(keys,keys[1:]):
  if n<=b:return x+(y-x)*sm((n-a)/(b-a))
 return keys[-1][1]
# Keep original clips recoverable but export only active actions.
for o in (r,s,k):
 if o.animation_data.action:o.animation_data.action.use_fake_user=True
 for tr in o.animation_data.nla_tracks:tr.mute=True
r.animation_data.action=r.animation_data.action.copy()
r.animation_data.action.name='Blitzo_Passed'
for c in list(r.animation_data.action.fcurves):
 if any(b.name in c.data_path for b in [u,l,h]):r.animation_data.action.fcurves.remove(c)
for o in [s,k]:o.animation_data.action=None
for key in k.key_blocks:key.value=0
keys=[m.shape_key_add(name='R_'+n,from_mix=False) for n in ['Open','Oppose','Index','Middle','Ring','Little']]
def weight(v,name):return sum(g.weight for g in v.groups if m.vertex_groups[g.group].name==name)
# Local dark fox points, reversible by assigning Material_0 to the second slot.
mat=bpy.data.materials.new('Fox points - hand draft')
mat.use_nodes=True
bs=mat.node_tree.nodes.get('Principled BSDF')
bs.inputs['Base Color'].default_value=(.039,.029,.025,1)
bs.inputs['Roughness'].default_value=.97
m.data.materials.append(mat)
paw=set()
for v in m.data.vertices:
 x,y,z=v.co
 if not (.26<abs(x)<.55 and -.36<y<-.025 and z<.025):continue
 name='hand_r' if x<0 else 'hand_l'
 wt=weight(v,name)
 if wt<.32:continue
 if z<.009:paw.add(v.index)
 if x>0 or z>-.025:continue
 t=sm((-.025-z)/.047)
 for g in list(v.groups):
  if g.group!=m.vertex_groups[name].index:m.vertex_groups[g.group].add([v.index],g.weight*(1-t),'REPLACE')
 m.vertex_groups[name].add([v.index],wt+(1-wt)*t,'REPLACE')
 p=(R@v.co-origin)*1000
 X,Y,Z=p
 thumb=X>-18 and Z>83 and Y>-88
 j=1 if thumb else 2 if Z>78 else 3 if Z>37 else 4 if Z>1 else 5
 q=pitch@(p-C)
 reach=sm((22-Y)/72)
 tip=sm((-Y-78)/53)
 # Thumb drops and crosses, distal pads travel around the near side.
 closed=q.copy()
 if thumb:
  closed.z-=52*reach;closed.y-=14*reach;closed.x+=9*reach
 else:
  closed.x+=29*tip+6*reach;closed.y+=19*tip
 closed.z+=max(0,-closed.z-79)*.78*reach
 def clear(a,radius):
  d=math.hypot(a.x,a.y)
  if d<radius:
   a.x*=radius/max(1,d);a.y*=radius/max(1,d)
  return a
 clear(closed,28.2)
 opened=q.copy()
 opened.x+=(-11 if not thumb else 17)*reach
 opened.z+=max(0,-opened.z-79)*.78*reach
 clear(opened,35)
 for ix,goal in [(0,opened),(j,closed)]:
  keys[ix].data[v.index].co+=R.to_3x3().inverted()@pitch.inverted()@(goal-q)*(.001*t)
# Smooth corrective displacement over welded neighbors, keeping UV splits together.
bypos={}
for v in m.data.vertices:
 bypos.setdefault(tuple(round(x,5) for x in v.co),[]).append(v.index)
near=[set() for v in m.data.vertices]
for e in m.data.edges:
 a,b=e.vertices;near[a].add(b);near[b].add(a)
for ids in bypos.values():
 if len(ids)>1:
  common=set.union(*(near[i] for i in ids))
  for i in ids:near[i]=common
for subset in [keys[:1],keys[1:]]:
 delta={i:sum((key.data[i].co-m.data.vertices[i].co for key in subset),V()) for i in paw if m.data.vertices[i].co.x<0}
 for _ in range(3):
  delta={i:.53*d+.47*sum((delta.get(j,V()) for j in near[i]),V())/max(1,len(near[i])) for i,d in delta.items()}
 for i,d in delta.items():
  v=m.data.vertices[i]
  key=max(subset,key=lambda a:(a.data[i].co-v.co).length)
  q=pitch@((R@(v.co+d)-origin)*1000-C)
  if q.z<2 and q.y<32:
   before=q.copy();clear(q,28.0 if len(subset)>1 else 34)
   d+=R.to_3x3().inverted()@pitch.inverted()@(q-before)*.001
  key.data[i].co=v.co+d
# Each low triangle stays outside a common tangent plane throughout closure.
ids=[i for i in paw if m.data.vertices[i].co.x<0]
basepts={i:pitch@((R@m.data.vertices[i].co-origin)*1000-C) for i in ids}
normals={}
for f in m.data.polygons:
 ii=f.vertices[:]
 if not all(i in basepts for i in ii):continue
 mid=sum((basepts[i] for i in ii),V())/3
 if mid.y>48 or mid.z>55:continue
 if mid.z<0:
  mid.x-=36*sm(-mid.z/62);mid.y-=5*sm(-mid.z/62)
 mid.z=0
 normals[tuple(j for i in ii for j in bypos[tuple(round(x,5) for x in m.data.vertices[i].co)] if j in basepts)]=mid.normalized()
for subset in (keys[:1],keys[1:]):
 choice={i:max(subset,key=lambda a:(a.data[i].co-m.data.vertices[i].co).length) for i in ids}
 pts={i:pitch@((R@choice[i].data[i].co-origin)*1000-C) for i in ids}
 support={ii:26.25*math.cos(math.remainder(math.atan2(d.y,d.x)-math.radians(7),math.pi/4))+.035 for ii,d in normals.items()}
 for repeat in range(12):
  for ii,d in normals.items():
   for i in ii:
    pts[i]+=d*max(0, (36 if len(subset)==1 else support[ii])-pts[i].dot(d))
 for i,pt in pts.items():
  choice[i].data[i].co=R.inverted()@(origin+(pitch.inverted()@pt+C)*.001)
for f in m.data.polygons:
 if sum(i in paw for i in f.vertices)>=2:f.material_index=1
def setrot(b,rot,n):
 old=b.rotation_quaternion.copy()
 b.matrix=M.Translation(b.head)@rot.to_4x4()
 b.rotation_quaternion.make_compatible(old)
 b.keyframe_insert('rotation_quaternion',frame=n)
 bpy.context.view_layer.update()
record=[]
for n in range(176):
 scene.frame_set(n)
 base=sample(n,[(0,V((-.24,-.47,.820))),(54,V((-.24,-.47,.820))),(70,V((-.24,-.49,.890))),(84,V((-.04,-.48,.852))),(90,V((-.04,-.48,.803))),(98,V((-.04,-.48,.803))),(110,V((-.07,-.49,.872))),(124,V((-.24,-.47,.870))),(132,V((-.24,-.47,.820)))])
 s.location=base-V((0,0,.9515));s.keyframe_insert('location',frame=n)
 off=sample(n,[(0,V((-.060,.124,.012))),(14,V((-.060,.124,.012))),(19,V((-.067,.133,.021))),(35,V((0,0,.115))),(46,V((0,0,0))),(140,V((0,0,0))),(153,V((0,0,.115))),(170,V((-.060,.124,.012)))])
 yaw=sample(n,[(0,-23),(19,-25),(35,-7),(70,-7),(84,24),(98,24),(110,20),(124,-7),(153,-7),(170,-23)])
 tilt=sample(n,[(0,10),(19,9),(34,-9),(46,0),(54,0),(70,-7),(84,-3),(90,0),(98,0),(110,-5),(124,-5),(132,0),(140,0),(153,-9),(170,10)])
 spin=M.Rotation(math.radians(yaw),3,'Z')@M.Rotation(math.radians(tilt),3,'X')
 rot=spin@pitch
 if 54<=n<=132:
  # Rotate around the contact point. Rise first so the rim clears the pad.
  rel=spin@M.Rotation(math.radians(7),3,'Z')
  s.location+=V((0,0,.225))-rel@V((0,0,.225))
 else:rel=M.Identity(3)
 s.rotation_mode='QUATERNION';s.rotation_quaternion=rel.to_quaternion()
 s.keyframe_insert('rotation_quaternion',frame=n);s.keyframe_insert('location',frame=n)
 W=s.location+rel@V((0,0,.225))+off+rot@(ref[2].translation-origin-C*.001)
 ax=(W-A).normalized();d=(W-A).length
 pole=V((-.025,.4,-1));pole=(pole-ax*pole.dot(ax)).normalized()
 a=(d*d+L*L-B*B)/(2*d)
 assert a<L,(n,d)
 E=A+ax*a+pole*math.sqrt(L*L-a*a)
 for i,(b,dir) in enumerate([(u,E-A),(l,W-E)]):
  old=ref[i+1].translation-ref[i].translation
  setrot(b,old.rotation_difference(dir).to_matrix()@ref[i].to_3x3(),n)
 setrot(h,rot@ref[2].to_3x3(),n)
 grip=sm((n-46)/8)*sm((140-n)/8)
 spread=sm((n-14)/18)*sm((170-n)/15)
 for i,key in enumerate(keys):
  key.value=spread*(1-grip) if i==0 else grip
  key.keyframe_insert('value',frame=n)
 err=(h.head-W).length*1000
 record.append((n,E.x,math.degrees((A-E).angle(W-E)),math.degrees((W-E).angle(h.tail-h.head)),err))
print('RANGE',[(min(a),max(a)) for a in zip(*record)])
print('HELD',max(x[3] for x in record[54:133]))
scene.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Blitzo.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('Blitzo.glb'),export_animation_mode='ACTIVE_ACTIONS',export_force_sampling=True,export_optimize_animation_size=False,export_morph_normal=False)
