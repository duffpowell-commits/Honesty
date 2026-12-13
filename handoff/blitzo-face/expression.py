"""Run with Blender 4.3.2 from the exact stamp proof. New output in cwd."""
import bpy,numpy as np,math,os,hashlib
from pathlib import Path
assert hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()=='cf1e5bdc3c563db081afc2ceb0cf7ad642e4fe6c006b31273e3c3667d9440004'
O=bpy.data.objects;body=O['blitzo_controls_Mesh_0_001'];lids=O['BlitzoLids'];scene=bpy.context.scene
scene.frame_set(0)
def arr(m):return np.array([v.co[:] for v in m.data.vertices])
v=arr(body);lv=arr(lids)
def sm(a):
 a=np.clip(a,0,1);return a*a*(3-2*a)
# Face coordinates in the inherited controls' orthographic calibration.
x,z,y=v.T;u=400+2000*x;t=1520-2000*y;d=-z*1000
a=abs(u-407);right=u<407
skin=sm((d-177)/42)*sm((326-d)/32)*sm((270-a)/65)
zone=skin*sm((t-102)/93)*sm((t-155+55*sm((a-45)/70))/52)*sm((339-t)/82)*(.76+.24*sm(a/70))
inner=sm((187-a)/125)
eye=np.exp(-((a-118)/72)**2-((t-np.where(right,226,239))/45)**2)
brow=np.exp(-((a-118)/93)**2-((t-(210-(a-55)*.49))/47)**2)
wide=sm((t-143)/55)*sm((300-t)/40)
def vec(dx=0,up=0,forward=0):
 return np.column_stack([a*0+dx,a*0-forward,a*0+up])/2000
shapes={
'AlertRest':vec(np.sign(x)*zone*inner*4,zone*(inner*41-14+3*brow+wide*np.clip((236-t)*.21,-7,8))),
'WryCorner':vec(0,skin*sm((a-82)/43)*np.exp(-((u-256)/49)**2-((t-307)/41)**2)*10),
'QuestionBrow':vec(0,zone*right*(22*brow+4*inner)),
'Caught':vec(0,zone*(12*brow+wide*np.clip((236-t)*.27,-10,11))),
}
# Follow the curved surface when shifting the textured eye area.
for name,sign in [('LookLeft',1),('LookRight',-1)]:
 dx=zone*eye*sign*16
 shapes[name]=vec(dx,3*zone*eye,-np.sign(x)*dx*.47)
# Project vertical displacements into a safe range for each face.
# Use one variable per welded point so UV seams move together.
faces=np.array([p.vertices[:] for p in body.data.polygons])
_,ind,weld=np.unique(v.round(6),axis=0,return_index=True,return_inverse=True)
weld=weld.flatten()
tri=weld[faces];pt=v[ind]
active=np.logical_or.reduce([np.linalg.norm(z[ind],axis=1)>1.e-7 for z in shapes.values()])
tri=tri[active[tri].any(1)]
def normals(p):
 a,b,c=p[tri].transpose(1,0,2);return np.cross(b-a,c-a)
n0=normals(pt);mag=np.linalg.norm(n0,axis=1)
tri=tri[mag>1.e-10];n0=normals(pt);mag=np.linalg.norm(n0,axis=1)
unit=n0/mag[:,None]
def fit(start,delta):
 p=pt+start+delta[ind]
 # Bound the signed projected area and the normal rotation atomically.
 for _ in range(45):
  n=normals(p)
  dot=(unit*n).sum(1)
  bad=np.where((dot<.47*mag)|(dot<.45*np.linalg.norm(n,axis=1)))[0]
  if not len(bad):break
  for j in bad:
   ii=tri[j];a,b,c=p[ii]
   n=np.cross(b-a,c-a)
   # Move local vertices towards the plane of their original triangle.
   q=unit[j];target=max(.53*mag[j],.49*np.linalg.norm(n))
   g=np.cross([b-c,c-a,a-b],q)
   g*=active[ii,None]
   p[ii]+=g*max(0,target-n.dot(q))/max(1e-14,(g*g).sum())
 return (p-pt-start)[weld]
zero=np.zeros_like(pt)
for key in ['AlertRest','WryCorner']:
 shapes[key]=fit(zero,shapes[key])
base=(shapes['AlertRest']+shapes['WryCorner'])[ind]
for key in ['LookLeft','LookRight']:shapes[key]=fit(base,shapes[key])
for key,look in [('QuestionBrow','LookLeft'),('Caught','LookRight')]:
 shapes[key]=fit(base+shapes[look][ind],shapes[key])
# Project the lid seams and their closed destinations onto the same rest triangles.
f=np.array([p.vertices[:] for p in body.data.polygons])
f=f[((d>162)&(t<316)&(t>28))[f].any(1)]
tri=v[f][:,:,[0,2]]
mat=(tri[:,:2]-tri[:,2:]).transpose(0,2,1)
good=abs(np.linalg.det(mat))>1e-12
f=f[good];tri=tri[good];inv=np.linalg.inv(mat[good])
def bindings(pts):
 ids=[];ws=[]
 for p in pts:
  uv=np.einsum('nij,nj->ni',inv,p[[0,2]]-tri[:,2])
  w=np.column_stack((uv,1-uv.sum(1)))
  err=np.abs((w*v[f,1]).sum(1)-(p[1]+.0018))+np.maximum(0,-w.min(1))*.1
  j=np.argmin(err);ids.append(f[j]);ws.append(w[j])
 return np.array(ids),np.array(ws)
def transfer(src,bind):
 ids,w=bind;return np.einsum('ni,nij->nj',w,src[ids])
op=bindings(lv)
controls=lids.data.shape_keys.key_blocks
closed=lv.copy()
for key in list(controls)[1:4]:closed+=np.array([i.co[:] for i in key.data])-lv
cl=bindings(closed)
def add(m,name,delta):
 k=m.shape_key_add(name=name,from_mix=False)
 k.data.foreach_set('co',np.asarray(arr(m)+delta,dtype='f').ravel())
 return k
bk={};lk={}
for name,delta in shapes.items():
 bk[name]=add(body,name,delta)
 if name!='WryCorner':lk[name]=add(lids,name,transfer(delta,op))
# Pure corrective deltas for main blink at baseline. Original lid keys untouched.
blink_delta=transfer(shapes['AlertRest'],cl)-transfer(shapes['AlertRest'],op)
blink_delta[lv[:,2]>.671]=0
corr=add(lids,'RestBlinkFit',blink_delta)
for o in (body,lids):
 k=o.data.shape_keys
 if k.animation_data and k.animation_data.action:
  k.animation_data.action=k.animation_data.action.copy()
def pulse(n,a,b,c,d):return float(sm((n-a)/(b-a))*sm((d-n)/(d-c)))
def put(key,val,n):
 key.value=val;key.keyframe_insert('value',frame=n)
for n in range(176):
 q=pulse(n,24,35,45,62);catch=pulse(n,103,108,115,129)
 vals=dict(AlertRest=1,WryCorner=1-.64*catch,QuestionBrow=q,Caught=catch,
           LookLeft=pulse(n,19,23,46,53),LookRight=pulse(n,99,102,114,123))
 blink=pulse(n,65,68,69,74)+pulse(n,133,136,137,141)
 for name,val in vals.items():
  put(bk[name],val,n)
  if name in lk:put(lk[name],val,n)
 put(controls['EyeLidLeftClosed'],blink+.29*q,n)
 put(controls['EyeLidRightClosed'],blink,n)
 put(controls['ThirdEyeClosed'],pulse(n,66,69,70,75)+pulse(n,134,137,138,142),n)
 put(corr,blink,n)
scene.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Face.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('Face.glb'),export_animation_mode='ACTIVE_ACTIONS',export_force_sampling=True,export_optimize_animation_size=False,export_morph_normal=False)
