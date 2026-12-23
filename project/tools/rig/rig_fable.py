# Rigs Vig's Fable-35k-768-mobile.glb onto the fox bone names Claude's cast rig uses.
# 1) drops the A-pose arms toward the body (a temporary arm rig, applied), 2) bone-heat weights on
# joint-to-joint bones, 3) rebuilds every bone vertical (unrotated rests, like the cast rigs) with the
# same heads and names, 4) exports a skinned GLB. Usage: python rig_fable.py -- in.glb out.glb
import bpy, sys, math
from mathutils import Vector, Matrix
args = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args[0])
mesh = [o for o in bpy.data.objects if o.type == 'MESH'][0]
mesh.name = "Fable"
Z0 = min((mesh.matrix_world @ v.co).z for v in mesh.data.vertices)
mesh.location.z -= Z0          # feet on the floor
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT'); mesh.select_set(True); bpy.context.view_layer.objects.active = mesh
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
DROP = math.radians(float(args[2]) if len(args) > 2 else 20.0)
SH = {'L': Vector((-0.215, -0.06, 1.33)), 'R': Vector((0.215, -0.06, 1.33))}
EL = {'L': Vector((-0.345, -0.06, 1.13)), 'R': Vector((0.345, -0.06, 1.13))}
WR = {'L': Vector((-0.465, -0.07, 0.94)), 'R': Vector((0.465, -0.07, 0.94))}
TIP = {'L': Vector((-0.50, -0.08, 0.80)), 'R': Vector((0.50, -0.08, 0.80))}

def armature(name, bones):
    arm = bpy.data.armatures.new(name); ob = bpy.data.objects.new(name, arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode='EDIT')
    made = {}
    for n, h, t, parent, deform in bones:
        b = arm.edit_bones.new(n); b.head = h; b.tail = t; b.roll = 0; b.use_deform = deform
        if parent: b.parent = made[parent]
        made[n] = b
    bpy.ops.object.mode_set(mode='OBJECT')
    return ob

def bind(ob):
    # Meshy meshes are not watertight, so bone heat fails on them. Weight a voxel-remeshed proxy,
    # then copy its weights onto the real mesh by nearest surface.
    bpy.ops.object.select_all(action='DESELECT'); mesh.select_set(True); bpy.context.view_layer.objects.active = mesh
    bpy.ops.object.duplicate(); proxy = bpy.context.active_object; proxy.name = "proxy"
    proxy.vertex_groups.clear()
    for m in list(proxy.modifiers): proxy.modifiers.remove(m)
    r = proxy.modifiers.new("vox", 'REMESH'); r.mode = 'VOXEL'; r.voxel_size = 0.011
    bpy.ops.object.modifier_apply(modifier="vox")
    bpy.ops.object.select_all(action='DESELECT'); proxy.select_set(True); ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    print("proxy verts", len(proxy.data.vertices), "proxy groups", len(proxy.vertex_groups),
          "proxy unweighted", sum(1 for v in proxy.data.vertices if len(v.groups) == 0))
    mesh.vertex_groups.clear()
    bpy.ops.object.select_all(action='DESELECT'); mesh.select_set(True); bpy.context.view_layer.objects.active = mesh
    dt = mesh.modifiers.new("dt", 'DATA_TRANSFER'); dt.object = proxy
    dt.use_vert_data = True; dt.data_types_verts = {'VGROUP_WEIGHTS'}; dt.vert_mapping = 'POLYINTERP_NEAREST'
    dt.layers_vgroup_select_src = 'ALL'; dt.layers_vgroup_select_dst = 'NAME'
    bpy.ops.object.datalayout_transfer(modifier="dt")
    bpy.ops.object.modifier_apply(modifier="dt")
    bpy.data.objects.remove(proxy, do_unlink=True)
    mesh.parent = ob
    am = mesh.modifiers.new("Armature", 'ARMATURE'); am.object = ob

# 1) drop the arms
tmp = [("body", Vector((0, -0.06, 0.6)), Vector((0, -0.06, 1.45)), None, True)]
for s in 'LR':
    tmp += [("up" + s, SH[s], EL[s], "body", True), ("lo" + s, EL[s], WR[s], "up" + s, True), ("pa" + s, WR[s], TIP[s], "lo" + s, True)]
t = armature("drop", tmp)
bind(t)
bpy.context.view_layer.objects.active = t
bpy.ops.object.mode_set(mode='POSE')
for s, sign in (('L', 1), ('R', -1)):
    pb = t.pose.bones["up" + s]
    pb.rotation_mode = 'XYZ'
    # swing the upper arm toward the body about the front-to-back axis
    axis = (pb.bone.matrix_local.to_3x3().inverted() @ Vector((0, 1, 0))).normalized()
    pb.rotation_mode = 'AXIS_ANGLE'
    pb.rotation_axis_angle = (-sign * DROP, axis.x, axis.y, axis.z)
bpy.ops.object.mode_set(mode='OBJECT')
bpy.context.view_layer.objects.active = mesh
for m in list(mesh.modifiers):
    bpy.ops.object.modifier_apply(modifier=m.name)
mesh.parent = None
mesh.vertex_groups.clear()
bpy.data.objects.remove(t, do_unlink=True)
def drop(p, s):
    sign = 1 if s == 'L' else -1
    rot = Matrix.Rotation(-sign * DROP, 3, 'Y')
    return SH[s] + rot @ (p - SH[s])
for s in 'LR':
    EL[s] = drop(EL[s], s); WR[s] = drop(WR[s], s); TIP[s] = drop(TIP[s], s)
    print("arm", s, "elbow", tuple(round(c, 3) for c in EL[s]), "wrist", tuple(round(c, 3) for c in WR[s]))

# 2) the fox bones, joint to joint, for weighting
J = {
 "hips": (Vector((0, -0.05, 0.93)), Vector((0, -0.06, 1.12))),
 "chest": (Vector((0, -0.06, 1.12)), Vector((0, -0.06, 1.46))),
 "head": (Vector((0, -0.06, 1.46)), Vector((0, -0.06, 1.86))),
 "tail": (Vector((-0.04, 0.14, 0.86)), Vector((-0.2, 0.16, 0.66))),
 "brush": (Vector((-0.2, 0.16, 0.66)), Vector((-0.33, 0.12, 0.38))),
}
for s in 'LR':
    x = -1 if s == 'L' else 1
    J["arm" + s] = (SH[s], EL[s]); J["elbow" + s] = (EL[s], WR[s]); J["paw" + s] = (WR[s], TIP[s])
    J["thigh" + s] = (Vector((x * 0.15, -0.05, 0.86)), Vector((x * 0.16, -0.05, 0.47)))
    J["shin" + s] = (Vector((x * 0.16, -0.05, 0.47)), Vector((x * 0.17, -0.05, 0.10)))
    J["foot" + s] = (Vector((x * 0.17, -0.05, 0.10)), Vector((x * 0.17, -0.2, 0.03)))
FACE = {"jaw": Vector((0, -0.16, 1.58)), "earL": Vector((-0.13, -0.02, 1.80)), "earR": Vector((0.13, -0.02, 1.80)),
        "browL": Vector((-0.06, -0.19, 1.71)), "browR": Vector((0.06, -0.19, 1.71)),
        "eye0": Vector((-0.055, -0.2, 1.67)), "eye1": Vector((0.055, -0.2, 1.67)), "eye2": Vector((0, -0.2, 1.73))}
PARENT = {"hips": None, "chest": "hips", "head": "chest", "tail": "hips", "brush": "tail",
          "armL": "chest", "elbowL": "armL", "pawL": "elbowL", "armR": "chest", "elbowR": "armR", "pawR": "elbowR",
          "thighL": "hips", "shinL": "thighL", "footL": "shinL", "thighR": "hips", "shinR": "thighR", "footR": "shinR"}
ORDER = ["hips", "chest", "head", "jaw", "earL", "browL", "earR", "browR", "eye0", "eye1", "eye2",
         "armL", "elbowL", "pawL", "armR", "elbowR", "pawR", "tail", "brush", "thighL", "shinL", "footL", "thighR", "shinR", "footR"]
import os
SKIP = os.environ.get("SKIP", "").split(",")
# Bone heat will not solve on this mesh, so weights come from distance to each bone's segment
# (a Gaussian falloff), four influences at most, then smoothed along the mesh.
import numpy as np
co = np.array([v.co[:] for v in mesh.data.vertices])
names = [n for n in ORDER if n in J]
SIG = {"hips": 0.11, "chest": 0.12, "head": 0.13, "tail": 0.06, "brush": 0.06}
def seg_dist(p, a, b):
    a = np.array(a[:]); b = np.array(b[:]); ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - (a + np.outer(t, ab)), axis=1)
W = np.stack([np.exp(-(seg_dist(co, *J[n]) / SIG.get(n, 0.055)) ** 2) for n in names], axis=1)
# a vertex on one side of the body never takes the other side's limb
for i, n in enumerate(names):
    if n[-1] in "LR" and n not in ("tail",):
        side = -1 if n.endswith("L") else 1
        W[co[:, 0] * side < -0.03, i] = 0
    if n[:3] in ("arm", "elb", "paw"):
        W[co[:, 1] > 0.05, i] = 0          # the tail hangs behind the left arm: arms never take it
    if n[:3] in ("elb", "paw"):
        W[(np.abs(co[:, 0]) < 0.255) & (co[:, 2] < 1.0), i] = 0   # nor the pouches on the hips by the hands
keep = np.argsort(-W, axis=1)[:, :4]
mask = np.zeros_like(W); np.put_along_axis(mask, keep, 1, axis=1); W *= mask
W /= np.maximum(W.sum(axis=1, keepdims=True), 1e-9)
mesh.vertex_groups.clear()
for i, n in enumerate(names):
    g = mesh.vertex_groups.new(name=n)
    for vi in np.nonzero(W[:, i] > 0.002)[0]:
        g.add([int(vi)], float(W[vi, i]), 'REPLACE')
bpy.ops.object.select_all(action='DESELECT'); mesh.select_set(True); bpy.context.view_layer.objects.active = mesh
bpy.ops.object.mode_set(mode='WEIGHT_PAINT')
bpy.ops.object.vertex_group_smooth(group_select_mode='ALL', factor=0.5, repeat=3)
bpy.ops.object.vertex_group_normalize_all(lock_active=False)
bpy.ops.object.mode_set(mode='OBJECT')
print("weighted groups", len(mesh.vertex_groups), "unweighted verts", sum(1 for v in mesh.data.vertices if len(v.groups) == 0), "of", len(mesh.data.vertices))

# 3) the same heads, every bone pointing straight up (unrotated rests, as the cast rigs have)
bones = []
for n in ORDER:
    h = J[n][0] if n in J else FACE[n]
    parent = PARENT.get(n, "head")
    bones.append((n, h, h + Vector((0, 0, 0.2)), parent, n in J))
rig = armature("Fable", bones)
mesh.parent = rig
mod = mesh.modifiers.new("Armature", 'ARMATURE'); mod.object = rig
bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); mesh.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=args[1], export_format='GLB', use_selection=True, export_animations=False,
                          export_skins=True, export_yup=True)
print("RIG DONE", args[1])
