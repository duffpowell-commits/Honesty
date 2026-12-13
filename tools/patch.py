from grip import *
buf=binbuf.copy()
def add(data,typ):
 while len(buf)%4:buf.append(0)
 arr=np.asarray(data,dtype='<f4')
 desc=dict(bufferView=len(doc['bufferViews']),componentType=5126,count=len(arr),type=typ)
 if typ=="VEC3":desc.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
 doc['bufferViews'].append(dict(buffer=0,byteLength=arr.nbytes,byteOffset=len(buf)))
 doc['accessors'].append(desc);buf.extend(arr.tobytes())
 return len(doc['accessors'])-1
mesh=doc['meshes'][0]
mesh['extras']['targetNames'].extend(['ThumbSpreadL','ThumbOpposeL','IndexFoldL','OuterCurlL'])
mesh['weights']+=[0]*4
face=mesh['primitives'][1];null=add(np.zeros_like(acc(face['attributes']['POSITION'])),'VEC3')
for delta in actions():
 p['targets'].append({'POSITION':add(delta,'VEC3')})
 face['targets'].append({'POSITION':null})
for clip in doc['animations']:
 for ch in clip['channels']:
  if ch['target']['path']=='weights':
   sampler=clip['samplers'][ch['sampler']]
   prev=acc(sampler['output']).reshape(-1,6)
   sampler['output']=add(np.column_stack([prev,np.zeros((len(prev),4))]).ravel(),'SCALAR')
doc['buffers'][0]['byteLength']=len(buf)
meta=json.dumps(doc,separators=(',',':')).encode();meta+=b' '*(-len(meta)%4)
Path('mini/torque.glb').write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(meta)+len(buf),len(meta),b'JSON')+meta+struct.pack('<I4s',len(buf),b'BIN\x00')+buf)
