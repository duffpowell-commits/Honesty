"""python overlap.py <set.glb> <node name or - for all but room>: how much of the shared UV sheet is claimed twice."""
import sys, json, struct, numpy as np, cv2
b = open(sys.argv[1], "rb").read(); n = struct.unpack("<I", b[12:16])[0]; g = json.loads(b[20:20+n]); d = b[28+n:]
def acc(i):
    a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]; t = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]; k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
    return np.frombuffer(d, t, a["count"]*k, v.get("byteOffset", 0)+a.get("byteOffset", 0)).reshape(-1, k)
S = 4096; tot = np.zeros((S, S), np.uint8); want = sys.argv[2:]
for m in g["nodes"]:
    if "mesh" not in m or (want and m["name"] not in want) or (not want and m["name"] == "room"): continue
    p = g["meshes"][m["mesh"]]["primitives"][0]; uv = acc(p["attributes"]["TEXCOORD_0"]); ix = acc(p["indices"]).reshape(-1, 3)
    for t in uv[ix]:
        c = t.mean(0); q = ((c+(t-c)*.86)*S).astype(np.int32); x0, y0 = q.min(0); x1, y1 = q.max(0)+1
        if x1-x0 < 14 or y1-y0 < 14: continue
        w = tot[y0:y1+1, x0:x1+1]; k = np.zeros(w.shape, np.uint8); cv2.fillConvexPoly(k, q-[x0, y0], 1); w += k
print(sys.argv[1], "used %.3f twice %.4f" % ((tot > 0).mean(), (tot > 1).mean()))
