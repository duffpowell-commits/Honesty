"""Builds sets in Blender from code. Coordinates are Godot's: x right, y up, z toward the camera, metres.
Everything is original geometry made here; no downloaded or generated meshes."""
import bpy, bmesh, math, random, os
import numpy as np
from mathutils import Matrix, Vector, Euler
DEC = os.environ.get("DEC", "/tmp/op/dec")
CONV = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
stack = [Matrix.Identity(4)]; group = ["n"]; groups = {}; mats = {}
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); stack[:] = [Matrix.Identity(4)]; group[:] = ["n"]; groups.clear(); mats.clear()
def xf(at=(0, 0, 0), rot=(0, 0, 0), s=1.0):
    r = Matrix.Rotation(math.radians(rot[1]), 4, 'Y') @ Matrix.Rotation(math.radians(rot[0]), 4, 'X') @ Matrix.Rotation(math.radians(rot[2]), 4, 'Z')
    sc = Matrix.Diagonal((*((s, s, s) if not hasattr(s, "__len__") else s), 1))
    return Matrix.Translation(at) @ r @ sc
class at:
    """with at((x,y,z), (rx,ry,rz)): children are placed relative to it."""
    def __init__(s, p=(0, 0, 0), rot=(0, 0, 0), k=1.0): s.m = xf(p, rot, k)
    def __enter__(s): stack.append(stack[-1] @ s.m)
    def __exit__(s, *a): stack.pop()
class grp:
    def __init__(s, n): s.n = n
    def __enter__(s): group.append(s.n)
    def __exit__(s, *a): group.pop()
def lin(h):
    h = h.lstrip("#"); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return tuple(x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c)
def mat(col, kind="flat", glow=0.0, grain=1.0):
    """flat: painted surface with a little unevenness; wood: grain; metal: brushed; img:<name>: a decal."""
    key = f"{col}|{kind}|{glow}|{grain}"
    if key in mats: return mats[key]
    m = bpy.data.materials.new(key); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); mats[key] = m
    out = nt.nodes.new("ShaderNodeOutputMaterial"); N = nt.nodes.new; L = nt.links.new
    if kind == "img":
        t = N("ShaderNodeTexImage"); t.image = bpy.data.images.load(f"{DEC}/{col}.png", check_existing=True); uv = N("ShaderNodeUVMap"); uv.uv_map = "src"; L(uv.outputs[0], t.inputs[0]); colr = t.outputs[0]
    else:
        base = (*lin(col), 1); g = N("ShaderNodeTexCoord"); mp = N("ShaderNodeMapping"); L(g.outputs["Object"], mp.inputs[0]); n = N("ShaderNodeTexNoise"); L(mp.outputs[0], n.inputs[0])
        if kind == "wood": mp.inputs["Scale"].default_value = (1.6, 14, 14); n.inputs["Scale"].default_value = 3.2; n.inputs["Detail"].default_value = 5; lo, hi = .64, 1.2
        elif kind == "woodv": mp.inputs["Scale"].default_value = (14, 14, 1.6); n.inputs["Scale"].default_value = 3.2; n.inputs["Detail"].default_value = 5; lo, hi = .64, 1.2
        elif kind == "woodz": mp.inputs["Scale"].default_value = (12, 1.3, 12); n.inputs["Scale"].default_value = 2.6; n.inputs["Detail"].default_value = 6; lo, hi = .7, 1.22
        elif kind == "cloth": n.inputs["Scale"].default_value = 26; n.inputs["Detail"].default_value = 3; lo, hi = .8, 1.16
        elif kind == "metal": n.inputs["Scale"].default_value = 9; lo, hi = .8, 1.25
        else: n.inputs["Scale"].default_value = 3.0; n.inputs["Detail"].default_value = 6; lo, hi = .84, 1.13
        lo, hi = 1-(1-lo)*grain, 1+(hi-1)*grain
        r = N("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .3; r.color_ramp.elements[1].position = .7
        r.color_ramp.elements[0].color = tuple(min(1, c*lo) for c in base[:3])+(1,); r.color_ramp.elements[1].color = tuple(min(1, c*hi) for c in base[:3])+(1,); L(n.outputs[0], r.inputs[0]); colr = r.outputs[0]
    if WEAR and glow <= 0: colr = worn(nt, colr, kind)
    if glow > 0:
        e = N("ShaderNodeEmission"); e.inputs[1].default_value = glow; L(colr, e.inputs[0]); L(e.outputs[0], out.inputs[0]); m.cycles.emission_sampling = 'AUTO' if glow >= 4.5 else 'NONE'
    else:
        b = N("ShaderNodeBsdfPrincipled"); L(colr, b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .45 if kind == "metal" else .8
        b.inputs["Metallic"].default_value = 0.0; b.inputs["Specular IOR Level"].default_value = 0.0; L(b.outputs[0], out.inputs[0])
    return m
WEAR = float(os.environ.get("WEAR", 1)); EDGE = .013      # how far a rub of light runs in from an edge, metres
def worn(nt, colr, kind):
    """The brush work the foxes have and a flat colour doesn't: strokes, a light rubbed edge, dark in the corners."""
    N = nt.nodes.new; L = nt.links.new
    def ramp(a, b, lo, hi, src): r = N("ShaderNodeMapRange"); r.inputs[1].default_value = a; r.inputs[2].default_value = b; r.inputs[3].default_value = lo; r.inputs[4].default_value = hi; L(src, r.inputs[0]); return r.outputs[0]
    def math_(op, a, b): m = N("ShaderNodeMath"); m.operation = op; [L(v, m.inputs[k]) if hasattr(v, "links") else setattr(m.inputs[k], "default_value", v) for k, v in ((0, a), (1, b))]; return m.outputs[0]
    def mul(c, f): m = N("ShaderNodeVectorMath"); m.operation = 'SCALE'; L(c, m.inputs[0]); L(f, m.inputs["Scale"]); return m.outputs[0]
    def blend(f, a, b): m = N("ShaderNodeMix"); m.data_type = 'RGBA'; L(f, m.inputs[0]); L(a, m.inputs[6]); [L(b, m.inputs[7]) if hasattr(b, "links") else setattr(m.inputs[7], "default_value", b)]; return m.outputs[2]
    tc = N("ShaderNodeTexCoord"); ao = N("ShaderNodeAmbientOcclusion"); ao.samples = 12; ao.inputs["Distance"].default_value = .11; dark = ramp(.25, .95, .5, 1.0, ao.outputs["AO"])
    if kind == "img": return mul(colr, ramp(.2, .9, .72, 1.0, ao.outputs["AO"]))
    def noise(scale, vec=(1, 1, 1), detail=4, rot=(0, 0, 0)): mp = N("ShaderNodeMapping"); mp.inputs["Scale"].default_value = vec; mp.inputs["Rotation"].default_value = rot; L(tc.outputs["Object"], mp.inputs[0]); n = N("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail; L(mp.outputs[0], n.inputs[0]); return n.outputs[0]
    strokes = ramp(.36, .64, 1-.13*WEAR, 1+.13*WEAR, noise(9, (1, 5.5, 5.5), 3, (.5, .3, .8))); wash = ramp(.35, .65, 1-.14*WEAR, 1+.12*WEAR, noise(1.7, detail=2)); c = mul(mul(colr, strokes), wash)
    cool = N("ShaderNodeVectorMath"); cool.operation = 'MULTIPLY'; L(c, cool.inputs[0]); cool.inputs[1].default_value = (.86, .93, 1.12); c = blend(ramp(.45, .7, 0, .55*WEAR, noise(2.6, detail=2, rot=(1, .4, 0))), c, cool.outputs[0])
    bv = N("ShaderNodeBevel"); bv.samples = 8; bv.inputs["Radius"].default_value = EDGE; ge = N("ShaderNodeNewGeometry"); dt = N("ShaderNodeVectorMath"); dt.operation = 'DOT_PRODUCT'; L(bv.outputs[0], dt.inputs[0]); L(ge.outputs["Normal"], dt.inputs[1])
    edge = math_("MULTIPLY", ramp(.985, .86, 0, 1, dt.outputs["Value"]), ramp(.3, .62, .25, 1, noise(22, detail=3))); out = math_("MULTIPLY", edge, ramp(.55, .95, 0, 1, ao.outputs["AO"]))      # only the edges that stick out
    lift = N("ShaderNodeVectorMath"); lift.operation = 'MULTIPLY_ADD'; L(c, lift.inputs[0]); lift.inputs[1].default_value = (1.75, 1.68, 1.55); lift.inputs[2].default_value = (.045, .036, .024); c = blend(math_("MULTIPLY", out, min(1, 1.1*WEAR)), c, lift.outputs[0])
    if kind in ("metal", "flat"): chips = ramp(.66, .70, 0, .5*WEAR, noise(34, detail=2)); c = blend(math_("MULTIPLY", chips, ramp(.99, .9, .12, 1, dt.outputs["Value"])), c, mul(c, ramp(0, 1, .55, .55, chips)))
    return mul(c, dark)
def img(n, glow=0.0): return mat(n, "img", glow)
def emit(bm, m, local, smooth=False, uvs=None):
    me = bpy.data.meshes.new("p")
    M = CONV @ stack[-1] @ local
    if M.determinant() < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    uvl = bm.loops.layers.uv.get("src") or bm.loops.layers.uv.new("src")
    bm.transform(M)
    for f in bm.faces: f.smooth = smooth
    bm.to_mesh(me); bm.free(); me.materials.append(m)
    if smooth: me.set_sharp_from_angle(angle=math.radians(40))
    o = bpy.data.objects.new("p", me); bpy.context.scene.collection.objects.link(o); groups.setdefault(group[-1], []).append(o); return o
def box(size, p, m, rot=(0, 0, 0), bev=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    b = min(size)*.14 if bev is None else bev; b = min(b, .035)
    if b > .003: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=1, affect='EDGES', profile=.5)
    return emit(bm, m, xf(p, rot))
def cyl(r, h, p, m, seg=12, r2=None, rot=(0, 0, 0), bev=0.0, caps=True):
    """Stands on y; p is its centre. r2: the top radius."""
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=caps, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=h)
    if bev: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z) < 1e-5], offset=bev, segments=1, affect='EDGES')
    return emit(bm, m, xf(p, rot) @ Matrix.Rotation(-math.pi/2, 4, 'X'), True)
def ball(r, p, m, k=(1, 1, 1), rot=(0, 0, 0), seg=12, rings=8):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r); return emit(bm, m, xf(p, rot, k) @ Matrix.Rotation(-math.pi/2, 4, 'X'), True)
def lathe(prof, p, m, seg=14, rot=(0, 0, 0)):
    """prof: [(radius, y), ...] bottom to top."""
    bm = bmesh.new(); rings = []
    for r, y in prof: rings.append([bm.verts.new((math.cos(2*math.pi*k/seg)*max(r, 1e-4), y, math.sin(2*math.pi*k/seg)*max(r, 1e-4))) for k in range(seg)])
    for a, b in zip(rings, rings[1:]):
        for k in range(seg): bm.faces.new((a[k], b[k], b[(k+1) % seg], a[(k+1) % seg]))
    if prof[0][0] > .001: bm.faces.new(rings[0])
    if prof[-1][0] > .001: bm.faces.new(rings[-1][::-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return emit(bm, m, xf(p, rot), True)
def torus(R, r, p, m, rot=(0, 0, 0), seg=18, sides=6, arc=1.0):
    n = max(3, int(seg*arc)+1) if arc < 1 else seg
    pts = [(math.cos(2*math.pi*arc*k/(n-1 if arc < 1 else n))*R, 0, math.sin(2*math.pi*arc*k/(n-1 if arc < 1 else n))*R) for k in range(n)]
    with at(p, rot): return tube(pts, r, m, sides, closed=arc >= 1)
def tube(pts, r, m, sides=6, closed=False):
    bm = bmesh.new(); P = [Vector(q) for q in pts]; n = len(P); rings = []; up = Vector((0, 1, 0))
    for k in range(n):
        t = (P[(k+1) % n]-P[k-1]) if closed else (P[min(k+1, n-1)]-P[max(k-1, 0)]); t.normalize()
        a = t.cross(up if abs(t.dot(up)) < .95 else Vector((1, 0, 0))).normalized(); b = t.cross(a); rr = r[k] if hasattr(r, "__len__") else r
        rings.append([bm.verts.new(P[k]+(a*math.cos(2*math.pi*j/sides)+b*math.sin(2*math.pi*j/sides))*rr) for j in range(sides)])
    for k in range(n if closed else n-1):
        A, B = rings[k], rings[(k+1) % n]
        off = 0
        if closed and k == n-1: off = min(range(sides), key=lambda o: sum((A[j].co-B[(j+o) % sides].co).length for j in range(sides)))
        for j in range(sides): bm.faces.new((A[j], A[(j+1) % sides], B[(j+1+off) % sides], B[(j+off) % sides]))
    if not closed: bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return emit(bm, m, Matrix.Identity(4), True)
def sag(a, b, drop, n=8): return [tuple(a[i]+(b[i]-a[i])*k/n-(drop*4*(k/n)*(1-k/n) if i == 1 else 0) for i in range(3)) for k in range(n+1)]
def quad(w, h, p, m, rot=(0, 0, 0), thick=0.0):
    """Faces +z. With thick it is a card with an edge."""
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("src"); v = [bm.verts.new((x*w/2, y*h/2, thick)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; f = bm.faces.new(v)
    for l, c in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[uvl].uv = c
    if thick:
        b = [bm.verts.new((q.co.x, q.co.y, 0)) for q in v]
        for k in range(4):
            e = bm.faces.new((v[k], b[k], b[(k+1) % 4], v[(k+1) % 4]))
            for l in e.loops: l[uvl].uv = (.02, .02)
    return emit(bm, m, xf(p, rot))
def flat(pts, p, m, rot=(0, 0, 0), z=0.0):
    """A flat polygon facing +z (an ink splat, a paw print), fanned from its middle."""
    bm = bmesh.new(); c = bm.verts.new((sum(q[0] for q in pts)/len(pts), sum(q[1] for q in pts)/len(pts), z)); v = [bm.verts.new((*q, z)) for q in pts]
    for k in range(len(v)): bm.faces.new((c, v[k], v[(k+1) % len(v)]))
    return emit(bm, m, xf(p, rot))
def oval(rx, ry, n=8, cx=0, cy=0): return [(cx+math.cos(2*math.pi*k/n)*rx, cy+math.sin(2*math.pi*k/n)*ry) for k in range(n)]
def prism(pts, depth, p, m, rot=(0, 0, 0), bev=0.0):
    """An outline (counter-clockwise, x/y) pushed out along z, centred on it."""
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, y, -depth/2)) for x, y in pts]); r = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, vec=(0, 0, depth), verts=[g for g in r["geom"] if isinstance(g, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bev: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bev, segments=1, affect='EDGES')
    return emit(bm, m, xf(p, rot))
def splat(r, p, m, rot=(0, 0, 0), seed=0, drops=6, grin=None):
    q = random.Random(seed); n = 18
    flat([(math.cos(2*math.pi*k/n)*r*(q.uniform(.9, 1.15) if k % 2 else q.uniform(.55, .75)), math.sin(2*math.pi*k/n)*r*(q.uniform(.9, 1.15) if k % 2 else q.uniform(.55, .75))) for k in range(n)], p, m, rot)
    with at(p, rot):
        for k in range(drops):
            a, d, s = q.uniform(0, 6.28), r*q.uniform(1.15, 1.6), r*q.uniform(.06, .15); flat(oval(s, s, 6), (math.cos(a)*d, math.sin(a)*d, 0), m)
        if grin:
            for s in (-1, 1): flat(oval(r*.09, r*.13, 6), (s*r*.26, r*.16, .004), grin)
            flat([(math.cos(math.pi+math.pi*k/7)*r*.4, math.sin(math.pi+math.pi*k/7)*r*.36-r*.04) for k in range(8)], (0, 0, .004), grin)
def paw(p, m, rot=(0, 0, 0), k=.1):
    with at(p, rot):
        flat(oval(k*.55, k*.45, 7), (0, 0, 0), m)
        for x, y in ((-.62, .5), (-.24, .85), (.24, .85), (.62, .5)): flat(oval(k*.2, k*.27, 6), (x*k, y*k, 0), m)
def lamp(p, col, w, r=.06, spot=None, to=None):
    d = bpy.data.lights.new("l", 'SPOT' if spot else 'POINT'); d.energy = w; d.color = lin(col); d.shadow_soft_size = r
    o = bpy.data.objects.new("l", d); q = stack[-1] @ Vector(p); o.location = CONV @ q
    if spot: d.spot_size = math.radians(spot); d.spot_blend = .8; t = CONV @ (stack[-1] @ Vector(to)); o.rotation_euler = (t-o.location).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.collection.objects.link(o)
def area(p, to, size, col, w):
    d = bpy.data.lights.new("a", 'AREA'); d.energy = w; d.color = lin(col); d.shape = 'RECTANGLE'; d.size, d.size_y = size; o = bpy.data.objects.new("a", d)
    o.location = CONV @ Vector(p); o.rotation_euler = ((CONV @ Vector(to))-o.location).to_track_quat('-Z', 'Y').to_euler(); bpy.context.scene.collection.objects.link(o)
# ---------------------------------------------------------------- finishing
def join(name, boost=2.0, density=None):
    obs = groups[name]; bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = name; groups[name] = [o]
    return o
def unwrap(objs, boost=2.0, dens=lambda m: 1.0, margin=.0012):
    """One shared bake UV over several joined objects; decals get `boost` times the texels."""
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.data.uv_layers.active = o.data.uv_layers.new(name="bake"); o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    for o in objs:     # equal texels per metre, then the boosts, face by face about the island's own origin
        me = o.data; uv = me.uv_layers["bake"].data; a3 = np.zeros(len(me.polygons)); me.polygons.foreach_get("area", a3); co = np.zeros(len(me.loops)*2); uv.foreach_get("uv", co); co = co.reshape(-1, 2)
        ks = [dens(m.name)*(boost if "|img|" in m.name else 1.0) for m in me.materials]
        for f in me.polygons:
            if ks[f.material_index] != 1.0: co[f.loop_start:f.loop_start+f.loop_total] *= ks[f.material_index]
        uv.foreach_set("uv", co.ravel())
    pack(margin); n = split_overlaps(objs)
    if n: pack(margin)
    print("UV", [o.name for o in objs], "faces given their own patch:", n, "left:", split_overlaps(objs, True))
def pack(margin):
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=margin, rotate=True, shape_method='AABB', margin_method='FRACTION'); bpy.ops.object.mode_set(mode='OBJECT')
def split_overlaps(objs, count=False, S=4096):
    """A concave part (a waisted neck, a flared bell) can fold over itself when it is flattened, and two faces would
    share one patch of paint. Finds those faces and gives each its own flat patch at the same scale."""
    import cv2
    seen = np.zeros((S, S), np.uint8); n = 0
    for o in objs:
        me = o.data; uv = me.uv_layers["bake"].data; co = np.zeros(len(me.loops)*2); uv.foreach_get("uv", co); co = co.reshape(-1, 2); bad = []; ratio = []
        for f in me.polygons:
            c = co[f.loop_start:f.loop_start+f.loop_total]; x, y = c[:, 0], c[:, 1]; ua = abs(np.dot(x, np.roll(y, 1))-np.dot(y, np.roll(x, 1)))/2
            if f.area > 1e-7: ratio.append(math.sqrt(ua/f.area))
            m = c.mean(0); q = ((m+(c-m)*.8)*S).astype(np.int32); x0, y0 = np.maximum(q.min(0), 0); x1, y1 = q.max(0)+1; w = seen[y0:y1+1, x0:x1+1]
            if min(x1-x0, y1-y0) < 5: continue
            k = np.zeros(w.shape, np.uint8); cv2.fillPoly(k, [q-[x0, y0]], 1)
            if (w[k > 0]).sum() > max(2, .22*k.sum()): bad.append((f, math.sqrt(ua/max(f.area, 1e-9))))
            else: w |= k
        n += len(bad)
        if count: continue
        r = float(np.median(ratio)) if ratio else 1
        for f, k in bad:
            nrm = f.normal; t = nrm.cross(Vector((0, 0, 1)) if abs(nrm.z) < .9 else Vector((1, 0, 0))).normalized(); b = nrm.cross(t); p0 = f.center; k = max(k, r*.6); off = random.random()
            for l in f.loop_indices: d = me.vertices[me.loops[l].vertex_index].co-p0; co[l] = (d.dot(t)*k+off, d.dot(b)*k+off*.7)
        uv.foreach_set("uv", co.ravel())
    return n
def clean(a, tmp):
    """Cycles' own denoiser on a baked light map: the map is shown to an orthographic camera on a glowing card."""
    h = a.shape[0]; old = bpy.context.window.scene; sc = bpy.data.scenes.new("dn"); bpy.context.window.scene = sc
    im = bpy.data.images.new("dn", h, h, float_buffer=True); p = np.ones((h, h, 4), np.float32); p[..., :3] = a[::-1]; im.pixels.foreach_set(p.ravel()); im.update()
    m = bpy.data.materials.new("dn"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); t = nt.nodes.new("ShaderNodeTexImage"); t.image = im; t.interpolation = 'Closest'; e = nt.nodes.new("ShaderNodeEmission"); o = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(t.outputs[0], e.inputs[0]); nt.links.new(e.outputs[0], o.inputs[0])
    bm = bmesh.new(); uv = bm.loops.layers.uv.new("u"); v = [bm.verts.new(q) for q in ((-.5, -.5, 0), (.5, -.5, 0), (.5, .5, 0), (-.5, .5, 0))]; f = bm.faces.new(v)
    for l, c in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[uv].uv = c
    me = bpy.data.meshes.new("dn"); bm.to_mesh(me); me.materials.append(m); sc.collection.objects.link(bpy.data.objects.new("dn", me)); c = bpy.data.cameras.new("dn"); c.type = 'ORTHO'; c.ortho_scale = 1; co = bpy.data.objects.new("dnc", c); co.location = (0, 0, 1); sc.collection.objects.link(co); sc.camera = co
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 1; sc.cycles.pixel_filter_type = 'BOX'; sc.cycles.use_denoising = True; sc.cycles.denoiser = 'OPENIMAGEDENOISE'; sc.cycles.denoising_input_passes = 'RGB'; sc.render.resolution_x = sc.render.resolution_y = h; sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_depth = '32'; sc.render.filepath = tmp
    bpy.ops.render.render(write_still=True, scene=sc.name); r = bpy.data.images.load(tmp); q = np.empty(h*h*4, np.float32); r.pixels.foreach_get(q); bpy.context.window.scene = old; return q.reshape(h, h, 4)[::-1][..., :3].copy()
def fill(a, m):
    """Colours every unpainted texel from the painted ones round it, coarse to fine, so nothing dark leaks in at an edge."""
    if a.shape[0] <= 8: w = m.sum(); return np.where(m[..., None] > 0, a, (a*m[..., None]).sum((0, 1))/max(w, 1))
    h = a.shape[0]//2; w = m.reshape(h, 2, h, 2).sum((1, 3)); c = (a*m[..., None]).reshape(h, 2, h, 2, 3).sum((1, 3))/np.maximum(w, 1)[..., None]
    up = fill(c.astype(np.float32), (w > 0).astype(np.float32)).repeat(2, 0).repeat(2, 1); return np.where(m[..., None] > 0, a, up).astype(np.float32)
def bake(objs, name, size, samples, out, bounces=3, light=.5):
    """Paint and light are baked apart: paint sharp at full size, light smaller, cleaned, then multiplied back on."""
    import cv2
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; c = sc.cycles; c.device = 'CPU'; c.use_adaptive_sampling = False; c.max_bounces = bounces; c.diffuse_bounces = bounces; c.glossy_bounces = 0; c.sample_clamp_indirect = 4; c.use_denoising = False
    b = sc.render.bake; b.margin = 0     # objects share one sheet, and one object's margin would paint over the next one's faces
    for o in objs: o.data.uv_layers.active = o.data.uv_layers["bake"]
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    def one(n, sz, kind, flt, spp):
        im = bpy.data.images.new(name+n, sz, sz, float_buffer=True, alpha=True); im.generated_color = (0, 0, 0, 0)
        for o in objs:
            for m in o.data.materials: q = m.node_tree.nodes.get("BAKE") or m.node_tree.nodes.new("ShaderNodeTexImage"); q.name = "BAKE"; q.image = im; m.node_tree.nodes.active = q
        c.samples = spp; bpy.ops.object.bake(type=kind, **({"pass_filter": flt} if flt else {})); a = np.empty(sz*sz*4, dtype=np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); a = a.reshape(sz, sz, 4)[::-1]; return fill(a[..., :3].copy(), (a[..., 3] > .5).astype(np.float32))
    paint = one("p", size, 'DIFFUSE', {'COLOR'}, 3); em = one("e", size, 'EMIT', None, 1); ls = int(size*light); li = one("l", ls, 'DIFFUSE', {'DIRECT', 'INDIRECT'}, samples)
    li = clean(li, f"{out}/{name}_dn.exr"); li = cv2.resize(li, (size, size), interpolation=cv2.INTER_CUBIC if light < 1 else cv2.INTER_LINEAR); a = paint*np.clip(li, 0, None)+em; np.save(f"{out}/{name}.npy", a.astype(np.float16)); return a
def export(objs, path):
    for o in objs:
        me = o.data; me.uv_layers.remove(me.uv_layers["src"]); me.materials.clear()
        for f in me.polygons: f.material_index = 0
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format='GLB', export_yup=True, export_materials='NONE', export_normals=False, export_animations=False)
def tris(o): return sum(len(f.vertices)-2 for f in o.data.polygons)
