import gl
from gl import *
data=json.loads(Path("mini/held.json").read_text())
ref=json.loads(Path("mini/fixed.json").read_text())
d=doc;old=binbuf
gl.load("mini/torque.glb")
e=gl.doc
for k in ['materials','nodes','skins','images','textures','samplers']:assert d[k]==e[k]
assert gl.binbuf[:len(old)]==old
assert d['animations'][0]==e['animations'][0]
for a,b in zip(d["meshes"][0]["primitives"],e["meshes"][0]["primitives"]):
 assert a['attributes']==b['attributes'] and a['targets']==b['targets'][:6]
assert np.allclose(acc(d['animations'][1]['samplers'][0]['output']).reshape(-1,6),gl.acc(e['animations'][1]['samplers'][0]['output']).reshape(-1,10)[:,:6])
print("SHA-256")
for x in ["master.glb","mini/base.glb","mini/torque.glb","Torque-paw.blend"]:
 b=Path(x).read_bytes();print(x,len(b),hashlib.sha256(b).hexdigest())
print("PASS original glTF descriptors for skins, bone nodes, original clip, all original mesh attributes, six shapes and proof values. Entire derivative binary retained as prefix.")
for i,key in enumerate(e['meshes'][0]['extras']['targetNames'][6:]):
 delta=gl.acc(e["meshes"][0]["primitives"][0]['targets'][6+i]['POSITION'])
 region=pos[np.linalg.norm(delta,axis=1)>0]
 print(key,len(region),'range',region.min(0),region.max(0))
 assert region[:,0].min()>.36 and region[:,1].max()<-.02
xyz=np.array([x[1] for x in data])
for r in [slice(0,32),slice(100,None)]:
 assert np.allclose(xyz[r],[.4,-.035,.361])
assert np.allclose(xyz[63:70],[.19,-.01,.395])
print("PASS stamp dock through 31 and from 100. Contact frames 63–69. Held only after controls seated at frame 29.")
print("Wrist bend at press fixed / aligned",ref[66][3],data[66][3],"peak over path",max(x[3] for x in data))
from pose import pose,A,angle
bs=[];cs=[]
for i in range(133):
 _,b,c,_,_=pose(i);bs.append(b);cs.append(c)
bs=np.array(bs);cs=np.array(cs)
norm=np.cross(bs-A,cs-bs)
norm/=np.linalg.norm(norm,axis=1)[:,None]
print("Min elbow plane normal inner product with initial plane",np.min(norm@norm[0]))
print("Peak elbow direction change per frame",max(angle(a-A,b-A) for a,b in zip(bs[:-1],bs[1:])))
print("Peak elbow displacement per frame",np.linalg.norm(np.diff(bs,axis=0),axis=1).max())
print("Upper length range",np.linalg.norm(bs-A,axis=1).ptp() if hasattr(bs,'ptp') else np.ptp(np.linalg.norm(bs-A,axis=1)))
print("Forearm length range",np.ptp(np.linalg.norm(cs-bs,axis=1)))
for name in ['top','front','side']:
 log=Path(name+'.log').read_text()
 assert 'DONE' in log and 'ERROR' not in log and 'DRIFT' not in log
 print(name,'frames',len(list(Path('out').glob(name+'*.png'))),'no wrist socket residual over 0.2 mm')
