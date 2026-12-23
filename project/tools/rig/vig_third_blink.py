#!/usr/bin/env python3
"""Adds the shape key `third_blink` to the hand-built Vig: his third eye closes and nothing else moves.

It is the part of his own `blink` key (all three eyes) that belongs to the third eye. Duff approved the
third-eye blink on the old rig (Dec 13); episode/stage.gd plays it through fox_walk/vig_mover.gd.

Run it again after vig.glb is rebuilt, from project/ (needs numpy):
    python3 tools/rig/vig_third_blink.py cast/hand/vig.glb
It replaces a `third_blink` that is already there. tests/vig_rig_tests.gd fails if the key is missing.
"""
import json, struct, sys
import numpy as np

# The third eye and its brow are above a shallow V that clears the brows of the other two (the model's own metres).
MIDDLE, LOW, RISE = 0.010, 0.686, 0.36
FULL = 1.12                  # `blink` leaves a sliver of white at 1.0


def main(path):
    raw = open(path, "rb").read()
    size = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + size])
    blob = bytearray(raw[28 + size:28 + size + j["buffers"][0]["byteLength"]])
    mesh = j["meshes"][0]
    prim, names = mesh["primitives"][0], mesh["extras"]["targetNames"]

    def view(i, kind, count, offset=0):
        return np.frombuffer(bytes(blob), kind, count, j["bufferViews"][i].get("byteOffset", 0) + offset)

    base = j["accessors"][prim["attributes"]["POSITION"]]
    at = view(base["bufferView"], "<f4", base["count"] * 3, base.get("byteOffset", 0)).reshape(-1, 3)
    blink = j["accessors"][prim["targets"][names.index("blink")]["POSITION"]]["sparse"]
    kind = {5123: "<u2", 5125: "<u4"}[blink["indices"]["componentType"]]
    index = view(blink["indices"]["bufferView"], kind, blink["count"], blink["indices"].get("byteOffset", 0))
    move = view(blink["values"]["bufferView"], "<f4", blink["count"] * 3, blink["values"].get("byteOffset", 0)).reshape(-1, 3)
    spot = at[index]
    mine = spot[:, 1] > LOW + RISE * np.abs(spot[:, 0] - MIDDLE)
    index, move, rest = index[mine], move[mine] * np.float32(FULL), np.linalg.norm(move[~mine], axis=1)
    near = [np.linalg.norm(spot[~mine][:, :2] - p[:2], axis=1).min() for p in at[index]]
    print("third eye: %d of %d points, nearest other blink point %.1f mm away" % (mine.sum(), len(mine), min(near) * 1000))
    if mine.sum() < 60 or not len(rest):
        sys.exit("that doesn't look like his third eye: check MIDDLE, LOW and RISE")

    def add(data):
        while len(blob) % 4:
            blob.append(0)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)})
        blob.extend(data)
        return len(j["bufferViews"]) - 1

    accessor = {"componentType": 5126, "count": base["count"], "type": "VEC3",
        "min": [float(min(0, v)) for v in move.min(0)], "max": [float(max(0, v)) for v in move.max(0)],
        "sparse": {"count": int(mine.sum()), "indices": {"bufferView": add(index.astype(kind).tobytes()), "componentType": blink["indices"]["componentType"]},
            "values": {"bufferView": add(move.astype("<f4").tobytes())}}}
    if "third_blink" in names:
        j["accessors"][prim["targets"][names.index("third_blink")]["POSITION"]] = accessor
    else:
        j["accessors"].append(accessor)
        prim["targets"].append({"POSITION": len(j["accessors"]) - 1})
        names.append("third_blink")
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
    print("wrote", path)


main(sys.argv[1])
