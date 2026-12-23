#!/usr/bin/env python3
"""Makes the turned-back cuffs of a hand-built fox ride on his forearm.

Torque's, Vig's and Claude's cuffs were modelled just above the elbow and skinned to the upper arm alone. With the
arm down that looks right. With the elbow bent the forearm left through the side of the cuff, which stayed behind
as an empty ring. This carries the cuffs and the end of the sleeve down over the elbow, onto the forearm, and
skins them to follow it. Nothing else moves: skeleton, clips, shape keys, paint and the arm inside stay.

Run it once on a freshly built model, from project/ (needs numpy and scipy):
    python3 tools/rig/ride_cuffs.py cast/hand/torque.glb 0.075
The number is how far down the cuffs go, in metres: 0.075 Torque, 0.07 Vig and Claude.
It refuses a model whose cuffs already follow the forearm.
"""
import json, struct, sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

KIND = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
unit = lambda v: v / np.linalg.norm(v)
ease = lambda x: (lambda c: c * c * (3 - 2 * c))(np.clip(x, 0, 1))


def turn(a, b, part):
    """Rotations that take direction a a `part` of the way to b."""
    axis = np.cross(a, b)
    angle = np.arctan2(np.linalg.norm(axis), a @ b) * np.asarray(part)
    axis = axis / max(np.linalg.norm(axis), 1e-9)
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    return np.eye(3) + np.sin(angle)[:, None, None] * k + (1 - np.cos(angle))[:, None, None] * (k @ k)


def main(path, down):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    blob = bytearray(raw[28 + n:28 + n + j["buffers"][0]["byteLength"]])
    prim, skin = j["meshes"][0]["primitives"][0], j["skins"][0]

    def place(i):
        c = j["accessors"][i]
        v = j["bufferViews"][c["bufferView"]]
        assert "byteStride" not in v and "sparse" not in c
        return v.get("byteOffset", 0) + c.get("byteOffset", 0), KIND[c["componentType"]], c["count"], WIDE[c["type"]]

    def read(i):
        o, k, count, w = place(i)
        return np.frombuffer(bytes(blob), k, count * w, o).reshape(count, w).copy()

    def write(i, data):
        o, k, count, w = place(i)
        blob[o:o + count * w * np.dtype(k).itemsize] = data.astype(k).tobytes()

    at = {k: prim["attributes"][k] for k in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0")}
    pos, nor, bones, weights = (read(at[k]) for k in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"))
    pos, nor, weights = pos.astype(float), nor.astype(float), weights.astype(float)
    faces = read(prim["indices"]).reshape(-1, 3).astype(int)
    names = [j["nodes"][k]["name"] for k in skin["joints"]]
    bind = read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    spot = lambda b: np.linalg.inv(bind[names.index(b)])[:3, 3]
    share = lambda b: (weights * (bones == names.index(b))).sum(1)
    _, same = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
    same = same.ravel()
    edges = np.vstack([faces[:, :2], faces[:, 1:]])
    size = same.max() + 1
    part = connected_components(coo_matrix((np.ones(len(edges)), (same[edges[:, 0]], same[edges[:, 1]])), (size, size)), directed=False)[1][same]
    for side in "lr":
        a, b, h = spot("upperarm_" + side), spot("lowerarm_" + side), spot("hand_" + side)
        u, v = unit(b - a), unit(h - b)
        upper, lower = share("upperarm_" + side), share("lowerarm_" + side)
        along = (pos - b) @ u
        wide = np.linalg.norm(pos - b - along[:, None] * u, axis=1)
        parts = [np.nonzero(part == p)[0] for p in np.unique(part[upper > .3])]
        # not the arm itself, nor anything up at the shoulder
        parts = [m for m in parts if along[m].max() < .06 and along[m].max() > -.18]
        sleeve = max(parts, key=len)
        rings = [m for m in parts if len(m) > 150 and along[m].min() > -.10 and upper[m].mean() > .99]
        if not rings:
            sys.exit("%s: no cuffs left behind on the upper arm" % path)
        top = min(along[m].min() for m in rings)
        # The sleeve stretches above the cuffs and goes down whole under them, so what they covered stays covered.
        slide = lambda x: down * ease((x - top + .125) / .12)
        # A badge is several pieces: they go down as one.
        flat = [m for m in parts if m is not sleeve and all(m is not r for r in rings) and len(m) >= 60 and along[m].mean() < top]
        for mine in parts:
            s = along[mine]
            away = pos[mine] - b - s[:, None] * u
            badge = [m for m in flat if np.linalg.norm(pos[m].mean(0) - pos[mine].mean(0)) < .055]
            if any(mine is r for r in rings):
                go = np.full(len(mine), down)
            elif mine is sleeve:
                go = slide(s)
            else:                                         # stitches, tabs, buttons and badges keep their shape
                go = np.full(len(mine), slide(along[badge[0]].mean() if badge else s.mean()))
            to = s + go
            part_way = ease((to + .03) / .06)
            spin = turn(u, v, part_way)
            line = np.where(to[:, None] < 0, to[:, None] * u, to[:, None] * v)
            pos[mine] = b + line + np.einsum("nij,nj->ni", spin, away)
            nor[mine] = np.einsum("nij,nj->ni", spin, nor[mine])
            follow = ease((to + .045) / .09)
            iu, il = names.index("upperarm_" + side), names.index("lowerarm_" + side)
            for i, f in zip(mine, follow):
                arm = weights[i][(bones[i] == iu) | (bones[i] == il)].sum()
                keep = [(bones[i][k], weights[i][k]) for k in range(4) if bones[i][k] not in (iu, il) and weights[i][k] > 0]
                keep = sorted(keep, key=lambda t: -t[1])[:2] + [(iu, arm * (1 - f)), (il, arm * f)]
                keep += [(0, 0.)] * (4 - len(keep))
                total = sum(w for _, w in keep)
                bones[i] = [k for k, _ in keep]
                weights[i] = [w / total for _, w in keep]
        print("%s arm: %d cuff bands now ride on the forearm" % (side, len(rings)))
    write(at["POSITION"], pos)
    write(at["NORMAL"], nor)
    write(at["JOINTS_0"], bones)
    write(at["WEIGHTS_0"], weights)
    c = j["accessors"][at["POSITION"]]
    c["min"], c["max"] = [[float(x) for x in f(pos.astype("<f4"), 0)] for f in (np.min, np.max)]
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        out.write(struct.pack("<I4s", len(text), b"JSON") + text)
        out.write(struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


main(sys.argv[1], float(sys.argv[2]))
