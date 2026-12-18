"""Put re-baked normal + AO into a LOD GLB. Where the bake covered a texel it wins; elsewhere the source
map stays (Vig's lid shares the atlas). AO goes in the ORM red channel and the body material gets an
occlusionTexture pointing at that ORM. usage: patch_maps.py LOD.glb BAKEDIR"""
import io, json, struct, sys
import numpy as np
from PIL import Image
lod, bdir = sys.argv[1], sys.argv[2]
b = open(lod, 'rb').read(); jl = struct.unpack('<I', b[12:16])[0]
J = json.loads(b[20:20 + jl]); BIN = bytearray(b[20 + jl + 8:])
prims = [p for m in J['meshes'] for p in m['primitives']]
body = max(prims, key=lambda p: J['accessors'][p['indices']]['count'])
mat = J['materials'][body['material']]

def img_of(texinfo):
    return J['textures'][texinfo['index']]['source']
def get(ii):
    v = J['bufferViews'][J['images'][ii]['bufferView']]
    return np.array(Image.open(io.BytesIO(bytes(BIN[v['byteOffset']:v['byteOffset'] + v['byteLength']]))).convert('RGB'))
new = {}
nb = np.array(Image.open(f'{bdir}/NORMAL.png')); ab = np.array(Image.open(f'{bdir}/AO.png'))
ni = img_of(mat['normalTexture']); n0 = get(ni)
# coverage = texels under the LOD body's own triangles (+4 px, the bake margin)
from PIL import ImageDraw, ImageFilter
def acc(i, dt, nc):
    a = J['accessors'][i]; v = J['bufferViews'][a['bufferView']]
    return np.frombuffer(bytes(BIN), dt, a['count'] * nc, v['byteOffset'] + a.get('byteOffset', 0)).reshape(a['count'], nc)
uvs = acc(body['attributes']['TEXCOORD_0'], np.float32, 2)
ia = J['accessors'][body['indices']]
tri = acc(body['indices'], np.uint16 if ia['componentType'] == 5123 else np.uint32, 1).reshape(-1, 3)
H, W = n0.shape[:2]
m = Image.new('L', (W, H), 0); d = ImageDraw.Draw(m)
for t in tri:
    d.polygon([(float(uvs[k, 0] * W), float(uvs[k, 1] * H)) for k in t], fill=255)
m = m.filter(ImageFilter.MaxFilter(9))
cov = (np.array(m) > 127)[..., None]
new[ni] = np.where(cov, nb[..., :3], n0)
oi = img_of(mat['pbrMetallicRoughness']['metallicRoughnessTexture']); o = get(oi)
o[..., 0] = np.where(cov[..., 0], ab[..., 0], 255)
new[oi] = o
mat['occlusionTexture'] = {'index': mat['pbrMetallicRoughness']['metallicRoughnessTexture']['index']}
print('coverage %.1f%%' % (cov.mean() * 100))

rep = {}
for ii, arr in new.items():
    s = io.BytesIO(); Image.fromarray(arr.astype(np.uint8)).save(s, 'PNG', optimize=True)
    J['images'][ii]['mimeType'] = 'image/png'
    rep[J['images'][ii]['bufferView']] = s.getvalue()
out = bytearray()
for vi, v in enumerate(J['bufferViews']):
    data = rep.get(vi, bytes(BIN[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]))
    while len(out) % 4: out += b'\0'
    v['byteOffset'] = len(out); v['byteLength'] = len(data); out += data
while len(out) % 4: out += b'\0'
J['buffers'][0]['byteLength'] = len(out)
js = json.dumps(J, separators=(',', ':')).encode(); js += b' ' * ((4 - len(js) % 4) % 4)
with open(lod, 'wb') as f:
    f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(out)))
    f.write(struct.pack('<II', len(js), 0x4E4F534A)); f.write(js)
    f.write(struct.pack('<II', len(out), 0x004E4942)); f.write(out)
print('patched', lod)
