"""Private Torque v2 rig proof. Usage: python torque.py path/to/Torque-35k-KinemIQ-talking.glb [output.glb]"""
import sys,struct,json,hashlib
from pathlib import Path
import numpy as np
from scipy.ndimage import median_filter, maximum_filter, gaussian_filter,map_coordinates
d=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(d).hexdigest()=='c18d92b13ca65fff8d7729afeba64892538c5912ebccc3d663dbab0b7bbe7564'
n=struct.unpack_from('<I',d,12)[0]
g=json.loads(d[20:20+n]);b=d[n+28:]
def acc(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];return np.frombuffer(b,{5123:'<u2',5126:'<f4'}[a['componentType']],count=a['count']*{'SCALAR':1,'VEC3':3}[a['type']],offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3)
p=acc(0);f=acc(5);x,y,z=p.T
def depthmap():
 pt=(p[:,[0,1]]-[.05,.65])*[600/.45,-600/.45]+300
 dep=np.full((600,600),-999.)
 poly=pt[f];ids=np.where((poly.min(1)<600).all(1)&(poly.max(1)>=0).all(1))[0]
 for i in ids:
  idx=f[i];r=poly[i];(u,v),(du,dv),(eu,ev)=[r[0],r[1]-r[0],r[2]-r[0]];det=du*ev-dv*eu
  if abs(det)<1e-6:continue
  a,c=np.maximum(0,np.ceil(r.min(0)).astype(int));bb,d=np.minimum(599,np.floor(r.max(0)).astype(int))
  yy,xx=np.mgrid[c:d+1,a:bb+1];l=((xx-u)*ev-(yy-v)*eu)/det;m=((yy-v)*du-(xx-u)*dv)/det;w=np.stack([1-l-m,l,m],2);zz=w@p[idx,2]
  good=(w>=-1e-6).all(2)&(zz>dep[yy,xx]);sy,sx=yy[good],xx[good];dep[sy,sx]=zz[good]
 return gaussian_filter(maximum_filter(median_filter(dep,3),3),1)
depth=depthmap()
names=['JawOpen','EyeLidLeftClosed','EyeLidRightClosed','ThirdEyeClosed','PawCurlLeft','PawCurlRight']
def smooth(v,lo,hi):
 t=np.clip((v-lo)/(hi-lo),0,1);return t*t*(3-2*t)
D=np.zeros((6,len(p),3),np.float32)
roll=smooth(y,.617,.598)*smooth(y,.545,.57)*smooth(z,.158,.235)*smooth(abs(x-.064),.063,.018)
D[0,:,1]=-.012*roll;D[0,:,2]=-.004*roll
for k,side in [(4,1),(5,-1)]:
 dist=(x-.053)*side
 t=smooth(dist,.314,.373)*smooth(-y,.067,.166)*smooth(-y,.207,.19)*smooth(z,.055,.087)
 D[k,:,0]=-.021*t*side;D[k,:,1]=.010*t
def project(u,v):
 return np.stack([.05+(u-300)*.00075,.65+(300-v)*.00075,map_coordinates(depth,[v,u],order=1)+.0016],axis=-1)
verts=[];deltas=[];faces=[];colors=[]
def fold(k,columns):
 N=25;M=8
 u=np.linspace(columns[0][0],columns[-1][0],N)
 top,bot=[np.interp(u,np.array(columns)[:,0],np.array(columns)[:,i]) for i in (1,2)]
 s=np.linspace(0,1,M)[:,None]
 base=project(np.broadcast_to(u,(M,N)),top+.65*s)
 far=project(np.broadcast_to(u,(M,N)),top+(bot-top)*s)
 if k==0:far[:,:,2]=base[:,:,2]-.002*s+.0006
 else:far[:,:,2]+=.0015*np.sin(np.pi*s)
 start=len(verts)
 for r in range(M):
  for i in range(N):
   idx=start+r*N+i
   verts.append(base[r,i]);delta=np.zeros((6,3));delta[k]=far[r,i]-base[r,i];deltas.append(delta)
   col=([28,14,18] if r<=5 else [65,30,34]) if k==0 else ([20,13,16] if r>=6 else [81-3*r,71-3*r,73-3*r])
   colors.append((np.array(col)/255)**2.2)
   if r<M-1 and i<N-1:faces.extend([[idx,idx+N,idx+1],[idx+N,idx+N+1,idx+1]])
fold(1,[(357,259,262),(367,247,263),(382,236,262),(399,230,260),(418,226,253),(429,225,240),(435,224,226)])
fold(2,[(202,224,226),(210,225,240),(221,226,252),(240,230,260),(259,236,262),(271,247,263),(279,259,262)])
fold(3,[(293,178,180),(298,177,194),(308,177,202),(322,178,204),(338,178,201),(351,179,193),(363,179,182)])
fold(0,[(278,362,363),(290,361,368),(304,358,373),(319,355,376),(334,360,374),(347,364,370),(359,361,362)])
verts=np.array(verts);faces=np.array(faces);deltas=np.array(deltas).transpose(1,0,2)
data=bytearray(b)
def add(a,fmt='VEC3',ctype=5126,bounds=False):
 arr=np.asarray(a,dtype={5126:'<f4',5123:'<u2',5121:'u1'}[ctype]);buf=arr.tobytes()
 g['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=len(buf)))
 data.extend(buf);data.extend(b'\0'*(-len(data)%4))
 entry=dict(bufferView=len(g['bufferViews'])-1,componentType=ctype,type=fmt,count=len(arr))
 if bounds:entry.update(min=arr.min(axis=0).reshape(-1).tolist(),max=arr.max(axis=0).reshape(-1).tolist())
 g['accessors'].append(entry);return len(g['accessors'])-1
def morph(arr):
 base=None;out=[]
 for a in arr:
  if a.any():idx=add(a,bounds=True)
  else:
   if base is None:base=add(a,bounds=True)
   idx=base
  out.append(dict(POSITION=idx))
 return out
mesh=g['meshes'][0];mesh.update(weights=[0]*6,extras=dict(targetNames=names))
mesh['primitives'][0]['targets']=morph(D)
g['materials'].append(dict(name='Torque_FacialFold',doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.95)))
A={'POSITION':add(verts,bounds=True),'NORMAL':add(np.tile([0,0,1],(len(verts),1))),'COLOR_0':add(colors),'JOINTS_0':add(np.tile([5,0,0,0],(len(verts),1)),'VEC4',5121),'WEIGHTS_0':add(np.tile([1,0,0,0],(len(verts),1)),'VEC4')}
mesh['primitives'].append(dict(attributes=A,material=1,indices=add(faces.ravel(),'SCALAR',5123),targets=morph(deltas)))
keys=np.array([[0,0,0,0,0,0,0],[.2,0,0,0,0,0,0],[.3,.5,0,0,0,0,0],[.48,1,0,0,0,0,0],[.7,0,0,0,0,0,0],[.81,0,1,1,1,0,0],[.89,0,1,1,1,0,0],[1.02,0,0,0,0,0,0],[1.3,.6,0,0,0,1,1],[1.6,0,0,0,0,1,1],[2,0,0,0,0,0,0]])
g['animations'].append(dict(name='Torque_ControlProof',samplers=[dict(input=add(keys[:,0],'SCALAR',bounds=True),output=add(keys[:,1:].ravel(),'SCALAR'),interpolation='LINEAR')],channels=[dict(sampler=0,target=dict(node=25,path='weights'))]))
g['buffers'][0]['byteLength']=len(data)
js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
raw=struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(data),len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
print(len(raw),hashlib.sha256(raw).hexdigest(),len(faces)+len(f))
if len(sys.argv)>2:
 with open(sys.argv[2],'xb') as out:out.write(raw)
