#!/usr/bin/env python3
"""Lays the fur inside a hand-built fox's ears down, so it reads as fur and not as a row of teeth.

Claude's, Blitzo's, Torque's and Draper's ear fur was five or six stiff white points across each ear, standing a
centimetre in front of it. From the side they stuck out past its edge like teeth in a jaw. This turns each lock up
the ear, starts it inside the edge, lets it follow the hollow of the ear, and shades it with the ear behind it.
The points had also left pale smudges baked into the fur of the head behind them, which show once they're gone, so those
are painted out, in the model's own picture and in the copy Godot keeps beside it. Nothing else changes: skeleton, clips,
shape keys, earrings and triangle count stay. Vig's already lie flat.

Run it once, after split_shapes.py, from project/ (needs numpy, scipy and Pillow):
    python3 tools/rig/soft_ears.py cast/hand/claude.glb
It refuses a model whose ear fur already lies down.
"""
import io, json, struct, sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
from PIL import Image

KIND = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
LOCK = 26                 # triangles in one lock of ear fur; nothing else on an ear has that many
UP = 0.72                 # how much of the way from across the ear to up along it a lock turns
IN = 0.007                # metres inside the ear's edge that a lock starts
OFF = 0.0012              # and how far it stands off the ear
THICK = 0.45              # of its old thickness
SOFT = 0.7                # how much of its shading comes from the ear behind it
NEAR = 0.040              # metres from the old points where a smudge can be, and
ROUND = 0.080             # how far out the clean fur is looked at to know its colour
CREAM = np.array([245.0, 226, 212])      # what the smudges lean toward
ease = lambda x: (lambda c: c * c * (3 - 2 * c))(np.clip(x, 0, 1))
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def clean(picture, pos, uv, faces, piece, skip, points):
    """Takes the points' pale smudges out of the fur near them. Returns the new picture."""
    im = np.asarray(picture).astype(float)
    h, w = im.shape[:2]
    old = cKDTree(points)
    f = faces[~np.isin(piece[faces[:, 0]], skip)]
    f = f[old.query(pos[f].mean(1))[0] < ROUND]
    ys, xs, at, of = [], [], [], []
    for t in f:
        q = uv[t] * [w, h] - 0.5
        lo, hi = np.floor(q.min(0)).astype(int) - 2, np.ceil(q.max(0)).astype(int) + 3       # and two pixels round it, for the seams
        gx, gy = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        d = (q[1, 0] - q[0, 0]) * (q[2, 1] - q[0, 1]) - (q[1, 1] - q[0, 1]) * (q[2, 0] - q[0, 0])
        if abs(d) < 1e-9:
            continue
        u = ((gx - q[0, 0]) * (q[2, 1] - q[0, 1]) - (gy - q[0, 1]) * (q[2, 0] - q[0, 0])) / d
        v = ((q[1, 0] - q[0, 0]) * (gy - q[0, 1]) - (q[1, 1] - q[0, 1]) * (gx - q[0, 0])) / d
        slack = 1.5 / max(np.sqrt(abs(d)), 1.0)
        ok = (u > -slack) & (v > -slack) & (u + v < 1 + slack) & (gx >= 0) & (gy >= 0) & (gx < w) & (gy < h)
        ys.append(gy[ok]); xs.append(gx[ok]); of.append(np.full(ok.sum(), piece[t[0]]))
        at.append(pos[t[0]] + u[ok][:, None] * (pos[t[1]] - pos[t[0]]) + v[ok][:, None] * (pos[t[2]] - pos[t[0]]))
    ys, xs, of, at = np.concatenate(ys), np.concatenate(xs), np.concatenate(of), np.concatenate(at)
    far = old.query(at)[0]
    new = im.copy()
    hair = np.median(im[ys[far >= NEAR], xs[far >= NEAR]], axis=0)
    for one in np.unique(of):
        near, ring = (of == one) & (far < NEAR), (of == one) & (far >= NEAR)
        if near.sum() < 20:
            continue
        here = im[ys[near], xs[near]]
        if ring.sum() >= 200:
            pick = np.where(ring)[0][:: max(1, ring.sum() // 6000)]
            fur = np.median(im[ys[pick], xs[pick]][cKDTree(at[pick]).query(at[near], k=min(200, len(pick)))[1]], axis=1)
        else:                                                      # a strand of hair all inside: its own least pale part
            pale = here @ (CREAM - hair)
            fur = np.median(here[pale <= np.quantile(pale, 0.3)], axis=0)[None].repeat(len(here), 0)
        lean = CREAM - fur
        much = np.clip(((here - fur) * lean).sum(1) / np.maximum((lean ** 2).sum(1), 1), 0, 1)
        much *= ease((NEAR - far[near]) / 0.008)
        new[ys[near], xs[near]] = here - much[:, None] * lean
    return Image.fromarray(np.clip(new, 0, 255).round().astype(np.uint8))


def main(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    blob = bytearray(raw[28 + n:28 + n + j["buffers"][0]["byteLength"]])
    fox = path.split("/")[-1].split(".")[0]
    prim = next(m for m in j["meshes"] if m["name"] == fox)["primitives"][0]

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

    at = prim["attributes"]
    pos, nor = read(at["POSITION"]).astype(float), read(at["NORMAL"]).astype(float)
    bones, weights = read(at["JOINTS_0"]), read(at["WEIGHTS_0"]).astype(float)
    weights /= weights.sum(1, keepdims=True)
    faces = read(prim["indices"]).reshape(-1, 3).astype(int)
    names = [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]
    _, same = np.unique((pos * 50000).round().astype(int), axis=0, return_inverse=True)
    same = same.ravel()
    e = np.vstack([same[faces[:, [0, 1]]], same[faces[:, [1, 2]]]])
    piece = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (same.max() + 1,) * 2), False)[1][same]
    size = np.bincount(piece[faces[:, 0]], minlength=piece.max() + 1)
    uv = read(at["TEXCOORD_0"]).astype(float)
    before = pos.copy()
    points, skip = [], []
    done = 0
    for side in ("ear_l", "ear_r"):
        on = np.where(bones == names.index(side), weights, 0).sum(1)
        mine = [c for c in np.unique(piece[on > 0.5]) if on[piece == c].mean() > 0.5]
        locks = [c for c in mine if size[c] == LOCK]
        if not locks:
            continue
        ear = piece == max(mine, key=lambda c: size[c])
        skip += mine
        points.append(before[np.isin(piece, locks)])
        tri = faces[ear[faces[:, 0]]]
        out = np.sign(pos[ear, 0].mean())                         # away from the middle of the head
        tip = pos[ear][pos[ear, 1].argmax()]
        low = pos[ear][pos[ear, 1] < np.quantile(pos[ear, 1], 0.15)].mean(0)
        along = unit((tip - low)[:2])

        a, b, c = (pos[tri[:, k]] for k in range(3))
        area = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
        ok = np.abs(area) > 1e-12

        def front(x, y):
            """The ear's own front face at (x, y): how far forward, and its normal. None off the ear."""
            u = ((x - a[:, 0]) * (c[:, 1] - a[:, 1]) - (y - a[:, 1]) * (c[:, 0] - a[:, 0])) / np.where(ok, area, 1)
            v = ((b[:, 0] - a[:, 0]) * (y - a[:, 1]) - (b[:, 1] - a[:, 1]) * (x - a[:, 0])) / np.where(ok, area, 1)
            hit = ok & (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6)
            if not hit.any():
                return None
            z = np.where(hit, a[:, 2] + u * (b[:, 2] - a[:, 2]) + v * (c[:, 2] - a[:, 2]), -9)
            k = z.argmax()
            m = nor[tri[k, 0]] * (1 - u[k] - v[k]) + nor[tri[k, 1]] * u[k] + nor[tri[k, 2]] * v[k]
            return z[k], m

        def edge(y):
            """Where the ear begins, on the side of the head, at height y."""
            for x in np.arange(0, 0.35, 0.001):
                if front(out * x, y) and front(out * (x + IN), y):
                    return x
            return None

        for rank, lock in enumerate(sorted(locks, key=lambda c: pos[piece == c, 1].mean())):
            me = np.where(piece == lock)[0]
            p = pos[me]
            mid = p.mean(0)
            axis = np.linalg.svd(p - mid)[2][0]
            axis = axis if axis[0] * out > 0 else -axis           # from the head side outward
            flat = unit(axis[:2])
            if flat @ along > 0.93:
                sys.exit("%s: the ear fur already lies down" % path)
            s = (p - mid) @ axis
            s -= s.min()
            across = np.array([-flat[1], flat[0]])
            w = (p - mid)[:, :2] @ across
            line = np.polyfit(s, p[:, 2], 2)
            t = p[:, 2] - np.polyval(line, s)                     # its thickness, off its own bent middle
            root = p[s < s.max() * 0.15].mean(0)
            way = unit(flat * (1 - UP) + along * UP)
            y0 = root[1] - 0.012
            x0 = edge(y0)
            while x0 is None:                                     # below the ear: start as low as it goes
                y0 += 0.004
                x0 = edge(y0)
            start = np.array([out * (x0 + IN), y0])
            reach = [1.0, 1.18, 0.92, 1.12, 0.96, 1.05][rank % 6]
            new = start + (s * reach)[:, None] * way + w[:, None] * np.array([-way[1], way[0]]) * np.sign(across @ np.array([-flat[1], flat[0]]))
            behind = np.zeros((len(me), 3))
            for k, (x, y) in enumerate(new):
                for back in np.linspace(0, 1, 60):                # off the ear: draw it back in toward its start
                    q = np.array([x, y]) * (1 - back) + start * back
                    got = front(*q)
                    if got:
                        break
                pos[me[k]] = [q[0], q[1], got[0] + OFF + max(t[k] - t.min(), 0) * THICK]
                behind[k] = got[1]
            f = faces[piece[faces[:, 0]] == lock]
            own = np.zeros_like(pos)
            g = np.cross(pos[f[:, 1]] - pos[f[:, 0]], pos[f[:, 2]] - pos[f[:, 0]])
            for k in range(3):
                np.add.at(own, f[:, k], g)
            nor[me] = unit(unit(own[me]) * (1 - SOFT) + unit(behind) * SOFT)
            done += 1
    if not done:
        sys.exit("%s: no ear fur found" % path)
    write(at["POSITION"], pos)
    write(at["NORMAL"], nor)
    image = next(i for i in j["images"] if i["name"].endswith("_col"))
    view = j["bufferViews"][image["bufferView"]]
    o = view.get("byteOffset", 0)
    picture = Image.open(io.BytesIO(bytes(blob[o:o + view["byteLength"]]))).convert("RGB")
    out = io.BytesIO()
    clean(picture, before, uv, faces, piece, skip, np.concatenate(points)).save(out, "JPEG", quality=95, subsampling=0)
    paint = out.getvalue()
    grow = -(-len(paint) // 4) * 4 - -(-view["byteLength"] // 4) * 4       # whatever comes after it moves by whole fours
    end = min([v.get("byteOffset", 0) for v in j["bufferViews"] if v.get("byteOffset", 0) > o] + [len(blob)])
    blob[o:end] = paint.ljust(end - o + grow, b"\0")
    for v in j["bufferViews"]:
        if v.get("byteOffset", 0) > o:
            v["byteOffset"] += grow
    view["byteLength"] = len(paint)
    j["buffers"][0]["byteLength"] = len(blob)
    open("%s_%s_rep_col.jpg" % (path[:-4], fox), "wb").write(paint)
    c = j["accessors"][at["POSITION"]]
    c["min"], c["max"] = (getattr(pos.astype("<f4"), k)(0).tolist() for k in ("min", "max"))
    head = json.dumps(j, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(blob)))
        f.write(struct.pack("<I4s", len(head), b"JSON") + head)
        f.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print("%s: %d locks of ear fur laid down" % (path, done))


main(sys.argv[1])
