"""Close hairline cracks between a LOD's open shells: every vertex on an open edge (after welding by
position) moves outward, in the surface's own plane, by D metres, so neighbouring shells overlap
instead of leaving a sliver of what is behind them. usage: grow_borders.py LOD.glb D (metres; 0.002 gameplay, 0.003 distant)"""
import json, struct, sys
import numpy as np
f, D = sys.argv[1], float(sys.argv[2])
b = bytearray(open(f, 'rb').read()); jl = struct.unpack('<I', b[12:16])[0]
J = json.loads(b[20:20 + jl]); off0 = 20 + jl + 8
CT = {5123: np.uint16, 5125: np.uint32, 5126: np.float32}
prims = [p for m in J['meshes'] for p in m['primitives']]
body = max(prims, key=lambda p: J['accessors'][p['indices']]['count'])
def view(i, nc):
    a = J['accessors'][i]; v = J['bufferViews'][a['bufferView']]
    o = off0 + v.get('byteOffset', 0) + a.get('byteOffset', 0)
    return o, np.frombuffer(bytes(b[o:o + a['count'] * nc * np.dtype(CT[a['componentType']]).itemsize]), CT[a['componentType']]).reshape(a['count'], nc).copy()
po, P = view(body['attributes']['POSITION'], 3)
_, T = view(body['indices'], 1); T = T.reshape(-1, 3).astype(np.int64)
_, wid = np.unique(np.round(P / 1e-5).astype(np.int64), axis=0, return_inverse=True); wid = wid.ravel()
t = wid[T]
E = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])           # directed edges
opp = np.concatenate([t[:, 2], t[:, 0], t[:, 1]])                       # the third corner
key = np.sort(E, 1); u, inv, cnt = np.unique(key, axis=0, return_inverse=True, return_counts=True)
border = cnt[inv.ravel()] == 1
W = np.zeros((wid.max() + 1, 3)); Wp = np.zeros((wid.max() + 1, 3))
rep = np.zeros(wid.max() + 1, np.int64); rep[wid] = np.arange(len(wid))
Q = P[rep]                                                               # welded positions
e = E[border]; o3 = opp[border]
a, c, x = Q[e[:, 0]], Q[e[:, 1]], Q[o3]
ed = c - a; n = np.cross(ed, x - a)
out = np.cross(ed, n)                                                    # in-plane, perpendicular to the edge
s = np.einsum('ij,ij->i', out, x - a); out[s > 0] *= -1                 # point away from the triangle
out /= np.linalg.norm(out, axis=1, keepdims=True) + 1e-12
np.add.at(W, e[:, 0], out); np.add.at(W, e[:, 1], out)
L = np.linalg.norm(W, axis=1, keepdims=True); moved = L[:, 0] > 1e-9
W[moved] /= L[moved]
P = P + D * W[wid]
b[po:po + P.size * 4] = P.astype(np.float32).tobytes()
a_ = J['accessors'][body['attributes']['POSITION']]; a_['min'] = P.min(0).tolist(); a_['max'] = P.max(0).tolist()
js = json.dumps(J, separators=(',', ':')).encode(); js += b' ' * ((4 - len(js) % 4) % 4)
binchunk = bytes(b[20 + jl:])
with open(f, 'wb') as fh:
    fh.write(struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + len(binchunk)))
    fh.write(struct.pack('<II', len(js), 0x4E4F534A)); fh.write(js); fh.write(binchunk)
print('grew', int(moved.sum()), 'border points by', D)
