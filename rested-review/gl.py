import sys, struct,json,hashlib
from pathlib import Path
import numpy as np
def load(f):
 global doc,binbuf,src,skin,p,at,pos,tris,js,w,uv,names,ib
 src=Path(f).read_bytes()
 n=struct.unpack_from('<I',src,12)[0]
 doc=json.loads(src[20:20+n])
 binbuf=bytearray(src[n+28:])
 skin=doc['skins'][0]; p=doc['meshes'][0]['primitives'][0];at=p['attributes']
 pos=acc(at['POSITION']);tris=acc(p['indices']).reshape(-1,3)
 js=acc(at['JOINTS_0']);w=acc(at['WEIGHTS_0']);uv=acc(at['TEXCOORD_0'])
 names=[doc['nodes'][j]['name'] for j in skin['joints']]
 ib=acc(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
def acc(id):
 a=doc['accessors'][id];b=doc['bufferViews'][a['bufferView']]
 d={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
 assert not b.get('byteStride')
 return np.frombuffer(binbuf,offset=a.get('byteOffset',0)+b.get('byteOffset',0),count=a['count']*dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)[a['type']],dtype=d).reshape(a['count'],-1)
load("../opening/grip.glb")
