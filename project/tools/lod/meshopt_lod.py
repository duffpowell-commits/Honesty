"""LOD tier of a Slop Wars fox GLB by in-place simplification (meshoptimizer), Foxboard triangle standard.

usage: meshopt_lod.py SOURCE.glb OUT.glb TARGET_TOTAL_TRIS TEX_SIZE

- The GLB's node graph, skin, inverse binds, animations and materials are copied unchanged, so the
  skeleton is the source skeleton byte for byte.
- Only the body mesh (largest primitive) is simplified: seam-aware collapse with a UV + normal
  attribute metric, so no triangle crosses a UV island and the source's baked maps (colour, ORM,
  normal) stay valid on the source UVs. Unused vertices are dropped.
- Skin weights are the source's (<= 4 influences); they are renormalised.
- Every embedded texture is resampled to TEX_SIZE (Lanczos), keeping its format.
"""
import io, json, struct, sys
import numpy as np
import meshoptimizer as mo
from PIL import Image

src, out, target_total, tex = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
prune = '--prune' in sys.argv

b = open(src, 'rb').read()
jl = struct.unpack('<I', b[12:16])[0]
J = json.loads(b[20:20 + jl])
rest = b[20 + jl:]
BIN = rest[8:8 + struct.unpack('<I', rest[0:4])[0]]

CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

def acc(i):
    a = J['accessors'][i]; v = J['bufferViews'][a['bufferView']]
    off = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    return np.frombuffer(BIN, CT[a['componentType']], a['count'] * NC[a['type']], off).reshape(a['count'], NC[a['type']]).copy()

prims = [(mi, pi, p) for mi, m in enumerate(J['meshes']) for pi, p in enumerate(m['primitives'])]
def ntri(p): return J['accessors'][p['indices']]['count'] // 3
body = max(prims, key=lambda t: ntri(t[2]))[2]
others = sum(ntri(p) for _, _, p in prims if p is not body)
target = target_total - others

attrs = {k: acc(v) for k, v in body['attributes'].items()}
idx = acc(body['indices']).ravel().astype(np.uint32)
pos = np.ascontiguousarray(attrs['POSITION'], np.float32)
nrm = attrs['NORMAL'].astype(np.float32)
uv = attrs['TEXCOORD_0'].astype(np.float32)
# attribute metric: UVs matter most (texture swim), then normals
va = np.ascontiguousarray(np.hstack([uv, nrm]), np.float32)
w = np.array([1.0, 1.0, 0.35, 0.35, 0.35], np.float32)

def run(tcount, err, opts):
    dst = np.zeros(idx.size, np.uint32)
    e = np.zeros(1, np.float32)
    import ctypes as C
    from meshoptimizer._loader import lib
    ef = C.c_float(0.0)
    P = lambda a, t: a.ctypes.data_as(C.POINTER(t))
    n = lib.meshopt_simplifyWithAttributes(P(dst, C.c_uint), P(idx, C.c_uint), C.c_size_t(idx.size), P(pos, C.c_float),
        C.c_size_t(len(pos)), C.c_size_t(12), P(va, C.c_float), C.c_size_t(va.shape[1] * 4), P(w, C.c_float),
        C.c_size_t(len(w)), C.POINTER(C.c_ubyte)(), C.c_size_t(tcount * 3), C.c_float(err), C.c_uint(opts), C.byref(ef))
    e[0] = ef.value
    return dst[:n], float(e[0])

opts = mo.SIMPLIFY_PRUNE if prune else 0
new, err = run(target, 1.0, opts)
# meshopt stops short of a target when seams block it; ask a little lower until the count lands
t = target
for _ in range(12):
    if new.size // 3 <= target * 1.02: break
    t = int(t * 0.9)
    new, err = run(t, 1.0, opts)
print(f'body {idx.size // 3} -> {new.size // 3} tris (target {target}), rel error {err:.4f}')

new = new.reshape(-1, 3).ravel()
remap = np.full(len(pos), 0xFFFFFFFF, np.uint32)
used = np.unique(new)
remap[used] = np.arange(len(used), dtype=np.uint32)
new = remap[new]
attrs = {k: v[used] for k, v in attrs.items()}
if 'WEIGHTS_0' in attrs:
    wv = attrs['WEIGHTS_0'].astype(np.float32); s = wv.sum(1, keepdims=True); s[s == 0] = 1
    attrs['WEIGHTS_0'] = wv / s

# ---------- rebuild the buffer ----------
replace = {}  # bufferView index -> bytes
for k, ai in body['attributes'].items():
    a = J['accessors'][ai]; arr = attrs[k].astype(CT[a['componentType']])
    replace[a['bufferView']] = arr.tobytes(); a['count'] = len(arr)
    if 'min' in a: a['min'] = arr.min(0).tolist(); a['max'] = arr.max(0).tolist()
ia = J['accessors'][body['indices']]
it = np.uint16 if len(used) < 65536 else np.uint32
ia['componentType'] = 5123 if it is np.uint16 else 5125
replace[ia['bufferView']] = new.astype(it).tobytes(); ia['count'] = int(new.size)
ia.pop('min', None); ia.pop('max', None)

for im in J.get('images', []):
    if 'bufferView' not in im: continue
    v = J['bufferViews'][im['bufferView']]
    raw = BIN[v.get('byteOffset', 0): v.get('byteOffset', 0) + v['byteLength']]
    pic = Image.open(io.BytesIO(raw))
    if max(pic.size) > tex:
        pic = pic.resize((tex, tex) if pic.size[0] == pic.size[1] else (tex, int(tex * pic.size[1] / pic.size[0])), Image.LANCZOS)
    o = io.BytesIO()
    if im.get('mimeType') == 'image/jpeg':
        pic.convert('RGB').save(o, 'JPEG', quality=90)
    else:
        pic.save(o, 'PNG', optimize=True)
    replace[im['bufferView']] = o.getvalue()

nb = bytearray()
for vi, v in enumerate(J['bufferViews']):
    data = replace.get(vi, BIN[v.get('byteOffset', 0): v.get('byteOffset', 0) + v['byteLength']])
    while len(nb) % 4: nb += b'\0'
    v['byteOffset'] = len(nb); v['byteLength'] = len(data); nb += data
while len(nb) % 4: nb += b'\0'
J['buffers'][0]['byteLength'] = len(nb)
js = json.dumps(J, separators=(',', ':')).encode()
js += b' ' * ((4 - len(js) % 4) % 4)
with open(out, 'wb') as f:
    f.write(struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(nb)))
    f.write(struct.pack('<II', len(js), 0x4E4F534A)); f.write(js)
    f.write(struct.pack('<II', len(nb), 0x004E4942)); f.write(nb)
total = new.size // 3 + others
print('LODINFO', json.dumps({'out': out, 'body_tris': new.size // 3, 'other_tris': others, 'total_tris': total,
                             'verts': len(used), 'rel_error': round(err, 4), 'bytes': len(js) + len(nb) + 28}))
