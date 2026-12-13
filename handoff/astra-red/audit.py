import bpy,numpy as np,math
O=bpy.data.objects;r=O['Blitzo_ActualRig'];m=O['blitzo_controls_Mesh_0_001'];s=O['StampProp']
u,l,h=[r.pose.bones[x+'arm_r'] for x in ['upper','lower']]+[r.pose.bones['hand_r']]
faces=np.array([p.vertices[:] for p in m.data.polygons if p.material_index and p.center.x<0])
ids=np.unique(faces)
held=[];w=[];el=[];planted=[]
for n in range(176):
 bpy.context.scene.frame_set(n)
 w.append(math.degrees(l.vector.angle(h.vector)))
 el.append(l.head.x)
 pose=s.matrix_world.inverted()@r.matrix_world@h.matrix
 if 54<=n<=132:held.append(np.array(pose))
 if n<=54 or n>=132:planted.append(np.array(s.matrix_world))
 if n in [46,50,54,70,90,110,132]:
  e=m.evaluated_get(bpy.context.evaluated_depsgraph_get())
  M=s.matrix_world.inverted()@m.matrix_world
  v=np.zeros((len(e.data.vertices),3))
  v[ids]=[M@e.data.vertices[i].co for i in ids]
  tri=v[faces]*750
  q=np.concatenate([a*tri[:,0]+b*tri[:,1]+(1-a-b)*tri[:,2] for a in np.arange(11)/10 for b in np.arange(11)/10 if a+b<=1])
  q=q[(q[:,2]<225)&(q[:,2]>120)]
  print('handle radius samples mm',n,np.linalg.norm(q[:,:2],axis=1).min(),'lowest pad',tri[:,:,2].min())
print('wrist max, held max, elbow x',max(w),max(w[54:133]),min(el),max(el))
print('planted matrix span',np.ptp(planted,axis=0).max(),'grip translation span mm',np.linalg.norm(np.ptp(held,axis=0)[:3,3])*750)
from mathutils.bvhtree import BVHTree
def bounds(obj):
 return BVHTree.FromPolygons([obj.matrix_world@v.co for v in obj.data.vertices],[p.vertices[:] for p in obj.data.polygons])
both=[p.vertices[:] for p in m.data.polygons if p.material_index]
used=set(i for f in both for i in f)
hits=[]; lows=[]; clearances=[]
for n in range(176):
 bpy.context.scene.frame_set(n)
 dg=bpy.context.evaluated_depsgraph_get()
 e=m.evaluated_get(dg)
 coords=[(0,0,0)]*len(m.data.vertices)
 for i in used:coords[i]=m.matrix_world@e.data.vertices[i].co
 paws=BVHTree.FromPolygons(coords,both)
 for obj in [O['StampHandle'],O['StampBody']]:
  if paws.overlap(bounds(obj)):hits.append((n,obj.name))
 lows.append(min((O['StampBody'].matrix_world@v.co).z for v in O['StampBody'].data.vertices))
 if 54<=n<=132:
  handle=bounds(O['StampHandle'])
  clearances.append(min(handle.find_nearest(coords[i])[3] for i in used))
print('mesh intersections',hits)
print('stamp bottom',[(n,round(lows[n],6)) for n in (0,54,70,90,98,132,175)])
print('nearest vertex to handle range (mm)',min(clearances)*1000,max(clearances)*1000)
# The handle is octagonal. Sample the triangle interiors against its eight flats.
bpy.context.scene.frame_set(54)
e=m.evaluated_get(bpy.context.evaluated_depsgraph_get())
M=s.matrix_world.inverted()@m.matrix_world
v=np.zeros((len(e.data.vertices),3))
v[ids]=[M@e.data.vertices[i].co for i in ids]
tri=v[faces]*750
axes=np.pi/8+np.arange(8)*np.pi/4
D=np.stack((np.cos(axes),np.sin(axes)))
best=100
for a in np.arange(41)/40:
 for b in np.arange(41)/40:
  if a+b>1:continue
  q=a*tri[:,0]+b*tri[:,1]+(1-a-b)*tri[:,2]
  q=q[(q[:,2]<225)&(q[:,2]>120)]
  best=min(best,(q[:,:2]@D).max(axis=1).min()-26.25*np.cos(np.pi/8))
print('f54 closest sampled octagon flat clearance mm',best)
