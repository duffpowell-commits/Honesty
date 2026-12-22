#!/usr/bin/env python3
"""Splits a hand-built fox into the parts that change shape and the part that doesn't.

Godot stores every shape key for every point of the mesh it is on. A fox has 14 or 15 shape keys that move only his
face, or only his paws, on a mesh of 51,000 to 62,000 points: about 12 of the 13 MB he takes up were copies of points
that never move. This puts the triangles the face shapes move on a mesh of their own, the ones the paw shapes
move on another, and leaves the rest without shape keys. All three keep the same skeleton, material and textures, every
point keeps its place, normal, paint and weights, and no triangle is added or dropped.

Run it last, once, on a finished model, from project/ (needs numpy):
    python3 tools/rig/split_shapes.py cast/hand/draper.glb
It refuses a model that is already split.
"""
import json, struct, sys
import numpy as np

KIND = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
PAWS = ("open_", "point_")
SMALL = 400                  # triangles: a loose piece, not the head it sits on


def main(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    blob = raw[28 + n:28 + n + j["buffers"][0]["byteLength"]]
    if len(j["meshes"]) != 1:
        sys.exit(f"{path}: already {len(j['meshes'])} meshes")
    mesh = j["meshes"][0]
    prim = mesh["primitives"][0]
    names = mesh["extras"]["targetNames"]

    def view(i, off, kind, count, w):
        o = j["bufferViews"][i].get("byteOffset", 0) + off
        return np.frombuffer(blob, kind, count * w, o).reshape(count, w)

    def read(i):
        c = j["accessors"][i]
        k, w = KIND[c["componentType"]], WIDE[c["type"]]
        out = view(c["bufferView"], c.get("byteOffset", 0), k, c["count"], w).copy() if "bufferView" in c else np.zeros((c["count"], w), k)
        if "sparse" in c:
            s = c["sparse"]
            at = view(s["indices"]["bufferView"], s["indices"].get("byteOffset", 0), KIND[s["indices"]["componentType"]], s["count"], 1).ravel()
            out[at] = view(s["values"]["bufferView"], s["values"].get("byteOffset", 0), k, s["count"], w)
        return out

    faces = read(prim["indices"]).reshape(-1, 3).astype(np.int64)
    base = {k: (read(i), j["accessors"][i]) for k, i in prim["attributes"].items()}
    targets = [{k: read(i) for k, i in t.items()} for t in prim["targets"]]
    count = len(base["POSITION"][0])
    moved = lambda pick: np.any([np.any([np.abs(v).max(1) > 0 for v in targets[t].values()], axis=0) for t in pick], axis=0)
    paws = [t for t, s in enumerate(names) if s.startswith(PAWS)]
    face = [t for t in range(len(names)) if t not in paws]
    on_paw, on_face = moved(paws), moved(face)
    assert not (on_paw & on_face).any(), "a point is moved by a face shape and a paw shape"
    f_paw, f_face = on_paw[faces].any(1), on_face[faces].any(1)
    assert not (f_paw & f_face).any()
    # A small loose piece that touches the face goes with it (eight slivers on Vig's). Left on the body, Godot drops it whole
    # from the simplified copies, and there would be a gap at the cut. Pieces are told apart by where their points are.
    same = np.unique(np.round(base["POSITION"][0], 5), axis=0, return_inverse=True)[1].ravel()
    piece = np.arange(same.max() + 1)
    rest = same[faces[~(f_paw | f_face)]]
    while True:
        low = piece[rest].min(1)
        before = piece.copy()
        for k in range(3):
            np.minimum.at(piece, rest[:, k], low)
        if (piece == before).all():
            break
    held, size = piece[same[faces[:, 0]]], np.bincount(piece[rest[:, 0]], minlength=len(piece))
    body = ~(f_paw | f_face)
    touching = np.unique(piece[np.intersect1d(same[faces[f_face]], rest)])
    f_face = f_face | (body & np.isin(held, touching[size[touching] < SMALL]))
    parts = [("", ~(f_paw | f_face), []), ("_face", f_face, face), ("_paws", f_paw, paws)]

    # Everything the mesh doesn't own (clips, skin, pictures) is copied over as it is.
    mine = {prim["indices"], *prim["attributes"].values(), *(i for t in prim["targets"] for i in t.values())}
    acc, views, out = [], [], bytearray()

    def store(data, **kw):
        while len(out) % 4:
            out.append(0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(data), **kw})
        out.extend(data)
        return len(views) - 1

    renum, review = {}, {}

    def carry(i):
        if i not in review:
            v = j["bufferViews"][i]
            o = v.get("byteOffset", 0)
            review[i] = store(blob[o:o + v["byteLength"]], **{k: x for k, x in v.items() if k in ("byteStride", "target")})
        return review[i]

    for i, c in enumerate(j["accessors"]):
        if i not in mine:
            c = dict(c)
            c["bufferView"] = carry(c["bufferView"])
            assert "sparse" not in c
            renum[i] = len(acc)
            acc.append(c)
    for a in j.get("animations", []):
        for s in a["samplers"]:
            s["input"], s["output"] = renum[s["input"]], renum[s["output"]]
    for s in j["skins"]:
        s["inverseBindMatrices"] = renum[s["inverseBindMatrices"]]
    for i in j["images"]:
        i["bufferView"] = carry(i["bufferView"])

    def array(data, like, target=None, box=False):
        c = {"bufferView": store(data.tobytes(), **({"target": target} if target else {})), "componentType": like["componentType"], "count": len(data), "type": like["type"]}
        if like.get("normalized"):
            c["normalized"] = True
        if box:
            c["min"], c["max"] = data.min(0).tolist(), data.max(0).tolist()
        acc.append(c)
        return len(acc) - 1

    node = next(k for k, x in enumerate(j["nodes"]) if x.get("mesh") == 0)
    meshes, said = [], []
    for tail, pick, shapes in parts:
        tri = faces[pick]
        used, tri = np.unique(tri, return_inverse=True)
        tri = tri.reshape(-1, 1)
        p = {"attributes": {k: array(v[used], c, 34962, k == "POSITION") for k, (v, c) in base.items()}, "material": prim["material"],
             "indices": array(tri.astype("<u2" if len(used) < 65535 else "<u4"), {"componentType": 5123 if len(used) < 65535 else 5125, "type": "SCALAR"}, 34963)}
        m = {"name": mesh["name"] + tail, "primitives": [p]}
        if shapes:
            p["targets"] = [{k: array(v[used], {"componentType": 5126, "type": "VEC3"}, None, k == "POSITION") for k, v in targets[t].items()} for t in shapes]
            m["extras"] = {"targetNames": [names[t] for t in shapes]}
            m["weights"] = [0.0] * len(shapes)
        meshes.append(m)
        said.append(f"{m['name']} {len(used)} points, {len(tri) // 3} triangles, {len(shapes)} shapes")
        if tail:
            j["nodes"].append({**{k: x for k, x in j["nodes"][node].items() if k not in ("children", "name", "mesh")}, "name": j["nodes"][node]["name"] + tail, "mesh": len(meshes) - 1})
            new = len(j["nodes"]) - 1
            up = next((x for x in j["nodes"] if node in x.get("children", [])), None)
            (up["children"] if up else j["scenes"][0]["nodes"]).append(new)
    j.update(meshes=meshes, accessors=acc, bufferViews=views)
    j["buffers"][0]["byteLength"] = len(out)
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    out += b"\0" * (-len(out) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(out), b"BIN\0") + out)
    print(path + ":", "; ".join(said), f"(was {count} points, {len(faces)} triangles, {len(names)} shapes)")


main(sys.argv[1])
