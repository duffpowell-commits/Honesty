#!/usr/bin/env python3
"""Derived copy of Vig's approved rig with only the third-eye lid's skin weights corrected (T-057).

Duff's call, Dec 13 2026: "Derived GLB copy". The approved rig (cast/vig_rig/vig_rig.glb, SHA-256
ef4bfc05...201b) stays byte for byte. In it, the lid mesh ThirdEyeUpperLid is weighted 100% to Head,
while the face under it is weighted to Head, neck_01 and spine_03, so any head pose away from the
rig's own (Blitzo's clips hold it about 13 degrees off) moves the face off the lid and the blink
closes below the eye. Here each lid vertex takes the blended joints and weights of the face vertices
nearest to where it rests when the eye is shut, so lid and face move together.

Only the bytes of the lid's JOINTS_0 and WEIGHTS_0 buffer views change: same file size, same JSON,
same positions, normals, UVs, blend shapes (pose and blink timing), materials, textures and logo.
The script checks that and refuses to write otherwise.

    python3 tools/rig/vig_lid_weights.py cast/vig_rig/vig_rig.glb cast/vig_rig/vig_rig_lidfix.glb
"""
import hashlib
import json
import struct
import sys

APPROVED = "ef4bfc05c13ab63114c4e81b60ab79d4dced66bfcd9cafa6f2770f656137201b"
LID, FACE = "ThirdEyeUpperLid", "Mesh_0.001"
# Face vertices considered: the forehead and brow around the third eye (metres, model space).
BOX = {"x": (-0.08, 0.08), "y": (0.62, 0.80), "z": (0.18, 1.0)}
K = 6


def main(src: str, dst: str) -> None:
    data = open(src, "rb").read()
    if hashlib.sha256(data).hexdigest() != APPROVED:
        sys.exit("input is not the approved rig")
    jlen = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(data[20:20 + jlen])
    blen = struct.unpack_from("<I", data, 20 + jlen)[0]
    bin_at = 20 + jlen + 8
    out = bytearray(data)

    def prim(mesh_node_name):
        node = next(n for n in gltf["nodes"] if n.get("name") == mesh_node_name)
        return node, gltf["meshes"][node["mesh"]]["primitives"][0]

    def view(acc_i):
        acc = gltf["accessors"][acc_i]
        bv = gltf["bufferViews"][acc["bufferView"]]
        start = bin_at + bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        return acc, bv, start

    def read(acc_i, fmt, width):
        acc, bv, start = view(acc_i)
        stride = bv.get("byteStride", struct.calcsize(fmt * width))
        return [struct.unpack_from("<" + fmt * width, data, start + i * stride) for i in range(acc["count"])]

    lid_node, lid = prim(LID)
    face_node, face = prim(FACE)
    if lid_node.get("skin") != face_node.get("skin"):
        sys.exit("lid and face use different skins")
    la, fa = lid["attributes"], face["attributes"]
    for key, fmt in (("JOINTS_0", 5121), ("WEIGHTS_0", 5126)):
        if gltf["accessors"][la[key]]["componentType"] != fmt or gltf["accessors"][fa[key]]["componentType"] != fmt:
            sys.exit("unexpected %s type" % key)
    lid_pos = read(la["POSITION"], "f", 3)
    face_pos = read(fa["POSITION"], "f", 3)
    face_j = read(fa["JOINTS_0"], "B", 4)
    face_w = read(fa["WEIGHTS_0"], "f", 4)
    near = [i for i, p in enumerate(face_pos)
            if BOX["x"][0] < p[0] < BOX["x"][1] and BOX["y"][0] < p[1] < BOX["y"][1] and BOX["z"][0] < p[2] < BOX["z"][1]]
    if len(near) < 50:
        sys.exit("too few face vertices near the third eye: %d" % len(near))

    acc_j, bv_j, at_j = view(la["JOINTS_0"])
    acc_w, bv_w, at_w = view(la["WEIGHTS_0"])
    sj = bv_j.get("byteStride", 4)
    sw = bv_w.get("byteStride", 16)
    joints_used = {}
    # Where each lid vertex sits when the eye is shut (the ThirdEyeClosed target): that is where it has to
    # follow the face. Its weights are the inverse-distance blend of the K nearest face vertices there.
    names_t = lid.get("extras", {}).get("targetNames") or gltf["meshes"][lid_node["mesh"]].get("extras", {}).get("targetNames", [])
    shut = names_t.index("ThirdEyeClosed") if "ThirdEyeClosed" in names_t else len(lid["targets"]) - 1
    delta = read(lid["targets"][shut]["POSITION"], "f", 3)
    for i, p in enumerate(lid_pos):
        q = tuple(p[a] + delta[i][a] for a in range(3))
        dist = sorted(((face_pos[k][0] - q[0]) ** 2 + (face_pos[k][1] - q[1]) ** 2 + (face_pos[k][2] - q[2]) ** 2, k) for k in near)[:K]
        mix = {}
        for d2, k in dist:
            inv = 1.0 / (d2 ** 0.5 + 1e-4)
            for j, x in zip(face_j[k], face_w[k]):
                if x > 0.0:
                    mix[j] = mix.get(j, 0.0) + x * inv
        top = sorted(mix.items(), key=lambda kv: -kv[1])[:4]
        total = sum(v for _, v in top)
        top = [(j, v / total) for j, v in top] + [(0, 0.0)] * (4 - len(top))
        struct.pack_into("<4B", out, at_j + i * sj, *[j for j, _ in top])
        struct.pack_into("<4f", out, at_w + i * sw, *[v for _, v in top])
        for j, x in top:
            if x > 0.0:
                joints_used[j] = joints_used.get(j, 0.0) + x

    # Nothing outside the lid's two buffer views may change.
    allowed = [(at_j, at_j + acc_j["count"] * sj), (at_w, at_w + acc_w["count"] * sw)]
    for i in range(len(data)):
        if data[i] != out[i] and not any(a <= i < b for a, b in allowed):
            sys.exit("byte %d outside the lid weights changed" % i)
    open(dst, "wb").write(out)
    names = [gltf["nodes"][j]["name"] for j in gltf["skins"][lid_node["skin"]]["joints"]]
    share = {names[j]: round(v / len(lid_pos), 3) for j, v in sorted(joints_used.items(), key=lambda kv: -kv[1])}
    print("lid vertices %d, face vertices sampled %d" % (len(lid_pos), len(near)))
    print("lid weight share now", share)
    print("changed bytes only in [%d, %d) and [%d, %d)" % (allowed[0] + allowed[1]))
    print("approved", APPROVED)
    print("derived ", hashlib.sha256(out).hexdigest(), len(out), "bytes (approved %d)" % len(data))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
