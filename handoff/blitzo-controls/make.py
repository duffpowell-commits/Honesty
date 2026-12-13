"""Blitzo only. python make.py /path/to/Blitzo-35k-KinemIQ-talking.glb
Python 3 + numpy. Leaves the source untouched. Emits a proof, not a game-ready asset."""
from pathlib import Path
import numpy as np, json, struct, hashlib, sys
src=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(src).hexdigest()=='0c776d022da5f4f5a97c38f5ebd027995565d6f115b4c46a9bfb9cfddfddb802'
k=20+struct.unpack_from('<I',src,12)[0]
g=json.loads(src[20:k]); bin0=src[k+8:]
def acc(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
 return np.frombuffer(bin0,{5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']],offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*{'VEC3':3,'SCALAR':1}[a['type']]).reshape(a['count'],-1)
p=acc(0);faces=acc(5).reshape(-1,3)
bb=bytearray(bin0)
def add(a,typ='VEC3',dtype='<f4'):
 a=np.asarray(a,dtype=dtype);bb.extend(b'\0'*(-len(bb)%4))
 v={'buffer':0,'byteOffset':len(bb),'byteLength':a.nbytes};bb.extend(a.tobytes());g['bufferViews'].append(v)
 ac={'bufferView':len(g['bufferViews'])-1,'componentType':5126 if dtype=='<f4' else 5123,'count':len(a),'type':typ}
 if typ=='VEC3':ac.update(min=a.min(0).tolist(),max=a.max(0).tolist())
 g['accessors'].append(ac);return len(g['accessors'])-1
def addshapes(mesh,shapes):
 mesh['extras']={'targetNames':list(shapes)};mesh['weights']=[0.]*len(shapes);mesh['primitives'][0]['targets']=[{'POSITION':add(a)} for a in shapes.values()]
def smooth(t):
 a=np.clip(t,0,1);return a*a*(3-2*a)
x,y,z=p.T
jaw=smooth((.567-y)/.029)*smooth((y-.46)/.051)*smooth((z-.183)/.08)*smooth((.079-np.abs(x-.003))/.046)
shapes={'JawOpen':np.stack((x*0,-.011*jaw,-.003*jaw),axis=-1)}
for side,name in [(1,'Left'),(-1,'Right')]:
 q=x*side
 fingers=smooth((-y-.091)/.065)*smooth((q-.33)/.047)*smooth((z-.052)/.074)
 theta=.39*fingers
 dx=q-.406;dy=y+.106
 shapes['PawCurl'+name]=np.stack((side*(dx*(np.cos(theta)-1)+dy*np.sin(theta)),dy*(np.cos(theta)-1)-dx*np.sin(theta),x*0),axis=-1)
edges=np.unique(np.sort(np.concatenate([faces[:,[0,1]],faces[:,[1,2]],faces[:,[2,0]]]),1),axis=0)
def lengths(a):return np.linalg.norm(a[edges[:,1]]-a[edges[:,0]],axis=1)
for name,d in shapes.items():
 l=lengths(p);ratio=lengths(p+d)[l>.00001]/l[l>.00001]
 print(name,'number displaced',np.sum(np.linalg.norm(d,axis=1)>0),'min/max edge ratio',ratio.min(),ratio.max(),'max displacement',np.linalg.norm(d,axis=1).max())
addshapes(g['meshes'][0],shapes)
# Fit the lids to the visible triangles of the actual rest face, not a flat plane.
t=faces[((y>.60)&(y<.74)&(z>.16)).reshape(-1)[faces].any(1)]
X,Y,Z=x[t].T,y[t].T,z[t].T
D=(Y[1]-Y[2])*(X[0]-X[2])+(X[2]-X[1])*(Y[0]-Y[2])
D[np.abs(D)<1e-12]=np.nan
def pos(u,v):
 xx=(u-400)/2000;yy=.76-v/2000
 a=((Y[1]-Y[2])*(xx-X[2])+(X[2]-X[1])*(yy-Y[2]))/D
 b=((Y[2]-Y[0])*(xx-X[2])+(X[0]-X[2])*(yy-Y[2]))/D;c=1-a-b
 zz=np.max((a*Z[0]+b*Z[1]+c*Z[2])[(a>=0)&(b>=0)&(c>=0)],initial=-1)
 if zz<.17:
  dist=(x-xx)**2+(y-yy)**2
  take=np.argsort(np.where(z>.17,dist,100.))[:8]
  ww=1/(dist[take]+1e-6)
  zz=np.average(z[take],weights=ww)
 assert zz>.17
 return [xx,yy,float(zz)+.0018]
params={
 'EyeLidLeftClosed':([460,478,501,526,557,582,602,623],[273,250,233,216,204,200,201,200],[273,275,273,270,260,246,225,200]),
 'EyeLidRightClosed':([189,210,241,265,287,319,340,353],[181,188,187,189,199,218,247,272],[181,214,241,252,261,269,272,272]),
 'ThirdEyeClosed':([327,351,380,414,445,477,502],[103,103,92,88,92,106,115],[103,126,151,164,164,142,115])}
verts=[];cols=[];idx=[];dest=[];labels=[]
for name,(xx,top,bot) in params.items():
 for row in [0,1]:
  for i,u in enumerate(np.linspace(xx[0]+.5,xx[-1]-.5,33)):
   a=np.interp(u,xx,top);b=np.interp(u,xx,bot);ss=(u-xx[0])/(xx[-1]-xx[0]); arch=np.sin(np.pi*ss)
   end=a+(b-a)*.71+arch*(1 if row==0 else -1)
   start=b if row else a
   for k,t0 in enumerate([0,.27,.54,.78,.86,.92,1]):
    v=start+(end-start)*t0
    verts.append(pos(u,start+(end-start)*t0*.008));dest.append(pos(u,v));labels.append(name)
    col=np.array([.48,.047,.033])*(1-.26*t0+.08*arch) if k<5 else [.018,.004,.006]
    cols.append(col)
    if k and i:
     h=len(verts)-1
     for tr in [[h-8,h-1,h],[h-8,h,h-7]]:idx.extend(tr[::-1] if row==0 else tr)
verts=np.array(verts);dest=np.array(dest);labels=np.array(labels)
norm=np.stack((verts[:,0]*7,np.zeros(len(verts)),np.ones(len(verts))),axis=-1);norm/=np.linalg.norm(norm,axis=1)[:,None]
attr={'POSITION':add(verts),'NORMAL':add(norm),'COLOR_0':add(cols),'JOINTS_0':add(np.tile([5,0,0,0],(len(verts),1)),'VEC4','<u2'),'WEIGHTS_0':add(np.tile([1,0,0,0],(len(verts),1)),'VEC4')}
g['materials'].append({'name':'Blitzo_Lids','doubleSided':True,'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.89}})
lids={'name':'BlitzoLids','primitives':[{'attributes':attr,'material':1,'indices':add(idx,'SCALAR','<u2')}]}
addshapes(lids,{name:(dest-verts)*(labels==name)[:,None] for name in params})
g['meshes'].append(lids);g['nodes'][26]['children'].append(len(g['nodes']));g['nodes'].append({'name':'BlitzoLids','mesh':1,'skin':0})
bb.extend(b'\0'*(-len(bb)%4));g['buffers'][0]['byteLength']=len(bb)
js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
data=struct.pack('<4s4I',b'glTF',2,28+len(js)+len(bb),len(js),0x4E4F534A)+js+struct.pack('<II',len(bb),0x004E4942)+bb
Path('Blitzo-controls-v1.glb').write_bytes(data);print(len(data),hashlib.sha256(data).hexdigest())
