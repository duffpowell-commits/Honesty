"""Check exported original material image bytes, animation tracks and gesture rates."""
import struct,json,hashlib,numpy as np
def parse(path):
 b=open(path,'rb').read()
 jlen=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+jlen]);blob=b[jlen+28:]
 def view(i):
  x=j['bufferViews'][i];start=x.get('byteOffset',0)
  return blob[start:start+x['byteLength']]
 def floats(i):
  data=j['accessors'][i]
  assert data['componentType']==5126
  return np.frombuffer(view(data['bufferView']),'<f4')
 imgs=[hashlib.sha256(view(i['bufferView'])).hexdigest() for i in j['images']]
 tracks={};a=j['animations'][0]
 for c in a['channels']:
  sam=a['samplers'][c['sampler']]
  target=c['target'];obj=j['nodes'][target['node']]
  times=floats(sam['input']);values=floats(sam['output']).reshape(len(times),-1)
  if target['path']=='weights':
   keys=j['meshes'][obj['mesh']]['extras']['targetNames']
   for name,v in zip(keys,values.T):tracks[(obj['name'],name)]=(times,v)
  else:tracks[(obj['name'],target['path'])]=(times,values)
 return imgs,tracks
src,a=parse('../blitzo-face/Face.glb');dst,b=parse('Smirk.glb')
assert src==dst
print('GLB image hashes match',src)
count=0
for k,(t,x) in a.items():
 y=b[k][1]
 if k[1] in ['Caught','LookLeft','LookRight','QuestionBrow','WryCorner','EyeLidLeftClosed']:
  print(k,'peak frame delta',round(float(np.abs(np.diff(x)).max()),4),'to',round(float(np.abs(np.diff(y)).max()),4))
 else:
  assert np.array_equal(t,b[k][0]) and np.array_equal(x,y),k
  count+=1
print(count,'unchanged tracks')
print('Closure',[(k,float(v.min()),float(v.max())) for k,(t,v) in b.items() if k[1] in ['LipSeal','TongueTuck']])
