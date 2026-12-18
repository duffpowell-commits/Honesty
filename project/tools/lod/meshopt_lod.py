"""LOD tier of a Slop Wars fox GLB by in-place simplification (meshoptimizer), Foxboard triangle standard.

usage: meshopt_lod.py SOURCE.glb OUT.glb TARGET_TOTAL_TRIS TEX_SIZE [--head=FRACTION] [--prune]

- The GLB's node graph, skin, inverse binds, animations and materials are copied unchanged, so the
  skeleton is the source skeleton byte for byte.
- Only the body mesh (largest primitive) is simplified: seam-aware collapse with a UV + normal
  attribute metric, so no triangle crosses a UV island and the source's baked maps (colour, ORM,
  normal) stay valid on the source UVs. Unused vertices are dropped.
- --head=F (batch 2, Duff's "better blending" note, Dec 18): the body mesh is split by dominant bone into
  head (Head + ears: face, hair, ears) and the rest; the head gets F of the budget and the rest gets the
  remainder, in two passes with the vertices on the split locked so the two halves still meet. The foxes'
  meshes are mostly open shells, so an even cut thins every shell and opens cracks in the face; giving the
  head about half the budget keeps the face, ear rings and hair close to the cut-in.
- Skin weights are the source's (<= 4 influences); they are renormalised.
- Every embedded texture is resampled to TEX_SIZE (Lanczos), keeping its format.
"""
import io, json, struct, sys
import numpy as np
import meshoptimizer as mo
from PIL import Image

src, out, target_total, tex = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
prune = '--prune' in sys.argv
head_frac = next((float(a.split('=')[1]) for a in sys.argv if a.startswith('--head=')), 0.0)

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

def run(tcount, err, opts, idx=idx, lock=None):
    dst = np.zeros(idx.size, np.uint32)
    e = np.zeros(1, np.float32)
    import ctypes as C
    from meshoptimizer._loader import lib
    ef = C.c_float(0.0)
    P = lambda a, t: a.ctypes.data_as(C.POINTER(t))
    n = lib.meshopt_simplifyWithAttributes(P(dst, C.c_uint), P(idx, C.c_uint), C.c_size_t(idx.size), P(pos, C.c_float),
        C.c_size_t(len(pos)), C.c_size_t(12), P(va, C.c_float), C.c_size_t(va.shape[1] * 4), P(w, C.c_float),
        C.c_size_t(len(w)), (lock.ctypes.data_as(C.POINTER(C.c_ubyte)) if lock is not None else C.POINTER(C.c_ubyte)()), C.c_size_t(tcount * 3), C.c_float(err), C.c_uint(opts), C.byref(ef))
    e[0] = ef.value
    return dst[:n], float(e[0])

opts = mo.SIMPLIFY_PRUNE if prune else 0
def hit(target, sub, lock):
    t = target
    got, err = run(t, 1.0, opts, sub, lock)
    for _ in range(14):
        if got.size // 3 <= target * 1.02: break
        t = int(t * 0.9)
        got, err = run(t, 1.0, opts, sub, lock)
    return got, err
if head_frac > 0:
    # spend more of the budget on the head (face, ears, hair): two passes, the seam between them locked
    sk = J['skins'][0]; names = [J['nodes'][j]['name'] for j in sk['joints']]
    jo = attrs['JOINTS_0']; wv = attrs['WEIGHTS_0'].astype(np.float32)
    dom = jo[np.arange(len(jo)), wv.argmax(1)]
    hv = np.isin(dom, [i for i, n in enumerate(names) if n == 'Head' or n.startswith('ear')])
    tri = idx.reshape(-1, 3); th = hv[tri].all(1)
    q = np.round(pos / 1e-5).astype(np.int64)
    _, wid = np.unique(q, axis=0, return_inverse=True); wid = wid.ravel()
    inh = np.zeros(wid.max() + 1, bool); inb = np.zeros(wid.max() + 1, bool)
    inh[wid[tri[th].ravel()]] = True; inb[wid[tri[~th].ravel()]] = True
    lock = (inh & inb)[wid].astype(np.uint8)
    ih = np.ascontiguousarray(tri[th].ravel(), np.uint32); ib = np.ascontiguousarray(tri[~th].ravel(), np.uint32)
    tgt_h = int(target * head_frac); tgt_b = target - tgt_h
    nh, eh = hit(tgt_h, ih, lock); nb_, eb = hit(tgt_b, ib, lock)
    new = np.concatenate([nh, nb_]); err = max(eh, eb)
    print(f'head {ih.size//3} -> {nh.size//3} (target {tgt_h}, err {eh:.4f}); body {ib.size//3} -> {nb_.size//3} (target {tgt_b}, err {eb:.4f}); locked {int(lock.sum())} verts')
else:
    new, err = hit(target, idx, None)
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
