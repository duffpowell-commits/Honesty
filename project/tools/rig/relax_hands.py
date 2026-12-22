#!/usr/bin/env python3
"""Relaxes the paws of a hand-built fox: fingers curl and close up at rest instead of fanning out.

The rig has no finger bones, so how a paw is modelled is how it always looks. This bends the fingers of
both paws at their knuckles (the model's own knuckle places) and adds four shape keys for the lines that
need something else: `open_l`, `open_r` (a flat, open paw) and `point_l`, `point_r` (one finger out).
episode/acting.gd drives them. Nothing but the paws moves: skeleton, clips, face keys and paint stay.

Run it once on a freshly built model, from project/ (needs numpy):
    python3 tools/rig/relax_hands.py cast/hand/blitzo.glb 1.05
The number is the size the paws were modelled at: 1.03 for Vig, 1.0 for Draper, 1.05 for the gloved foxes.
It refuses a model that already has the keys.
"""
import json, struct, sys
import numpy as np

A = np.array
FINGER = (.036, .013, -.011, -.033)          # each finger's place across the paw, first finger to last
LONG = (.049, .055, .052, .045)
MADE = dict(knuckle=(.02, .10, .18, .30), middle=(.77, .85, .93, 1.05), fan=(1.32, 1.45), thumb=((.020, .030, -.004), (.050, .056, -.014), (.082, .066, -.026)))
REST = dict(knuckle=(.34, .44, .54, .64), middle=(1.10, 1.24, 1.38, 1.50), fan=(1.14, 1.10), thumb=((.020, .030, -.004), (.054, .047, -.018), (.085, .044, -.036)))
OPEN = dict(knuckle=(.02, .00, .02, .06), middle=(.16, .14, .18, .24), fan=(1.22, 1.32), thumb=((.020, .030, -.004), (.050, .056, -.010), (.080, .070, -.016)))
POINT = dict(knuckle=(.06, 1.20, 1.26, 1.32), middle=(.16, 2.65, 2.70, 2.75), fan=(1.05, 1.02), thumb=((.020, .030, -.004), (.054, .040, -.024), (.082, .020, -.040)))
unit = lambda v: v / np.linalg.norm(v)
ease = lambda x: (lambda c: c * c * (3 - 2 * c))(np.clip(x, 0, 1))


def chains(p):
    """The joints of the four fingers and the thumb for a pose, in the paw's own axes: along, across to the thumb, out of its back."""
    out = []
    for i, o in enumerate(FINGER):
        k, m, L = p["knuckle"][i], p["middle"][i], LONG[i]
        a = A([.078 - .004 * abs(i - 1), o, .004])
        b = A([a[0] + L * np.cos(k), o * p["fan"][0], a[2] - L * np.sin(k)])
        out.append([a, b, A([b[0] + L * .82 * np.cos(m), o * p["fan"][1], b[2] - L * .82 * np.sin(m)])])
    return out + [[A(q) for q in p["thumb"]]]


def frame(d):
    side = unit(A([0., 1., 0.]) - d * d[1])
    return np.stack([d, side, np.cross(d, side)], 1)


def gap(q, a, b):
    t = np.clip(((q - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(q - a - t[:, None] * (b - a), axis=1)


def bend(q, n, to):
    """Points and normals of a paw as modelled -> the same paw in another pose."""
    was, now = chains(MADE), chains(to)
    far = np.stack([np.minimum(gap(q, *c[:2]), gap(q, *c[1:])) for c in was], 1)
    far[:, 4] -= .004
    near = np.exp(-((far - far.min(1, keepdims=True)) / .0045) ** 2)
    near /= near.sum(1, keepdims=True)
    P, N, left = np.zeros_like(q), np.zeros_like(n), np.ones(len(q))
    for i, (w, t) in enumerate(zip(was, now)):
        d0, d1 = unit(w[1] - w[0]), unit(w[2] - w[1])
        R0, R1 = frame(unit(t[1] - t[0])) @ frame(d0).T, frame(unit(t[2] - t[1])) @ frame(d1).T
        s = (q - w[0]) @ d0
        base = ease((s + .012) / .024) if i < 4 else ease((s - .006) / .026)
        tip = ease(((q - w[1]) @ unit(d0 + d1) + .009) / .018)
        a, b = near[:, i] * base * (1 - tip), near[:, i] * base * tip
        P += a[:, None] * ((q - w[0]) @ R0.T + t[0]) + b[:, None] * ((q - w[1]) @ R1.T + t[1])
        N += a[:, None] * (n @ R0.T) + b[:, None] * (n @ R1.T)
        left -= a + b
    N += left[:, None] * n
    return P + left[:, None] * q, N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)


def main(path, size):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    blob = bytearray(raw[28 + n:28 + n + j["buffers"][0]["byteLength"]])
    mesh, skin = j["meshes"][0], j["skins"][0]
    prim, names = mesh["primitives"][0], mesh["extras"]["targetNames"]
    if "open_l" in names:
        sys.exit("%s has relaxed paws already" % path)
    KIND = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
    WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

    def place(i):
        c = j["accessors"][i]
        v = j["bufferViews"][c["bufferView"]]
        assert "byteStride" not in v and "sparse" not in c
        return v.get("byteOffset", 0) + c.get("byteOffset", 0), KIND[c["componentType"]], c["count"], WIDE[c["type"]]

    def read(i):
        o, k, count, w = place(i)
        return np.frombuffer(bytes(blob), k, count * w, o).reshape(count, w).copy()

    at, nor = read(prim["attributes"]["POSITION"]).astype(float), read(prim["attributes"]["NORMAL"]).astype(float)
    bones, weights = read(prim["attributes"]["JOINTS_0"]), read(prim["attributes"]["WEIGHTS_0"])
    bind = read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    names_of = [j["nodes"][k]["name"] for k in skin["joints"]]
    spot = lambda b: np.linalg.inv(bind[names_of.index(b)])[:3, 3]
    new, new_n, keys = at.copy(), nor.copy(), {}
    for side, m in (("l", 1), ("r", -1)):
        h, e = spot("hand_" + side), spot("lowerarm_" + side)
        u = unit(unit(h - e) * .74 + A([m * .12, -.83, .10]) * .26)
        back = A([m * .86, .28, .42])
        back = unit(back - u * (back @ u))
        across = np.cross(u, back)
        across = across if across[2] > 0 else -across
        axes = np.stack([u, across, back])
        mine = np.nonzero((weights * (bones == names_of.index("hand_" + side))).sum(1) > .55)[0]
        q, nq = (at[mine] - h) @ axes.T / size, nor[mine] @ axes.T
        paw = (q[:, 0] > .015) & (np.abs(q[:, 1]) < .12) & (np.abs(q[:, 2]) < .10)
        mine, q, nq = mine[paw], q[paw], nq[paw]
        done = {k: bend(q, nq, p) for k, p in (("rest", REST), ("open", OPEN), ("point", POINT))}
        world = lambda x: x @ axes * size + h
        new[mine], new_n[mine] = world(done["rest"][0]), done["rest"][1] @ axes
        for k in ("open", "point"):
            keys["%s_%s" % (k, side)] = (mine, world(done[k][0]) - world(done["rest"][0]), (done[k][1] - done["rest"][1]) @ axes)
        print("%s paw: %d points, fingertips move %.0f mm" % (side, len(mine), 1000 * np.linalg.norm(new[mine] - at[mine], axis=1).max()))

    def write(i, data):
        o, k, count, w = place(i)
        blob[o:o + count * w * np.dtype(k).itemsize] = data.astype(k).tobytes()

    write(prim["attributes"]["POSITION"], new)
    write(prim["attributes"]["NORMAL"], new_n)
    c = j["accessors"][prim["attributes"]["POSITION"]]
    c["min"], c["max"] = [[float(v) for v in f(new.astype("<f4"), 0)] for f in (np.min, np.max)]

    def add(data):
        while len(blob) % 4:
            blob.append(0)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)})
        blob.extend(data)
        return len(j["bufferViews"]) - 1

    for k in ("open_l", "open_r", "point_l", "point_r"):
        index, *moves = keys[k]
        target = {}
        # the normals go along, or a folded finger is lit as if it still stood out
        for what, move in zip(("POSITION", "NORMAL"), moves):
            move = move.astype("<f4")
            j["accessors"].append({"componentType": 5126, "count": len(at), "type": "VEC3", "min": [float(min(0, v)) for v in move.min(0)],
                "max": [float(max(0, v)) for v in move.max(0)], "sparse": {"count": len(index), "indices": {"bufferView": add(index.astype("<u4").tobytes()),
                "componentType": 5125}, "values": {"bufferView": add(move.tobytes())}}})
            target[what] = len(j["accessors"]) - 1
        prim["targets"].append(target)
        names.append(k)
        mesh["weights"].append(0)
    while len(blob) % 4:
        blob.append(0)
    j["buffers"][0]["byteLength"] = len(blob)
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        out.write(struct.pack("<I4s", len(text), b"JSON") + text)
        out.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)


main(sys.argv[1], float(sys.argv[2]))
