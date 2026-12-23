"""Builds one enemy from code: shapes from tools/sets/setlib.py (the studio's own kit), a skeleton, clips, and one
baked picture. Coordinates are Godot's: x right, y up, z toward the camera, metres; an enemy stands on y=0 facing +z.
Everything is original geometry made here. Nothing is downloaded, bought or generated. One
enemy, Fable (Unsupervised), wears the game's own Fable model as he is, because being the same fox is the point of him."""
import os, sys, math, json, struct, random, time
HERE = os.path.dirname(os.path.abspath(__file__)); PROJ = os.path.dirname(os.path.dirname(HERE))
os.environ.setdefault("DEC", "/tmp/foes/dec"); os.makedirs(os.environ["DEC"], exist_ok=True)
sys.path.insert(0, os.path.join(PROJ, "tools", "sets"))
import setlib as L; from setlib import *
import numpy as np, bpy, bmesh
from mathutils import Matrix, Vector, Quaternion
FPS = 24
bones, clips, meta, whole = [], {}, {}, []      # whole: skinned models taken as they are, with their own picture
def start(): reset(); bones.clear(); clips.clear(); meta.clear(); META.clear(); whole.clear()
META = {}
def info(**k): META.update(k)
# ---------------------------------------------------------------- skeleton
def bone(n, parent, p): bones.append((n, parent, Vector(p))); return n
def pivot(n): return next(b[2] for b in bones if b[0] == n)
on = grp                       # with on("head"): everything built inside follows that bone
class chain:
    """with chain(["neck1","neck2"], end): shapes built inside bend smoothly along those bones."""
    def __init__(s, names, end, soft=.4): s.n, s.end, s.soft = names, Vector(end), soft
    def __enter__(s): group.append("~%d" % id(s)); return s
    def __exit__(s, *a):
        g = group.pop(); P = [pivot(b) for b in s.n]+[s.end]
        for o in groups.pop(g, []):
            W = {b: [] for b in s.n}
            for v in o.data.vertices:
                q = CONV.inverted() @ v.co; best = (1e9, 0, 0)
                for k in range(len(P)-1):
                    d = P[k+1]-P[k]; f = max(0, min(1, (q-P[k]).dot(d)/max(d.length_squared, 1e-9))); e = (q-(P[k]+d*f)).length
                    if e < best[0]-1e-6: best = (e, k, f)
                _, k, f = best; w = {k: 1.0}
                if f < s.soft and k > 0: a = .5+.5*f/s.soft; w = {k: a, k-1: 1-a}
                elif f > 1-s.soft and k < len(P)-2: a = .5*(f-1+s.soft)/s.soft; w = {k: 1-a, k+1: a}
                for b, x in w.items(): W[s.n[b]].append((v.index, x))
            for b, l in W.items():
                if l:
                    vg = o.vertex_groups.new(name=b)
                    for i, x in l: vg.add([i], x, 'REPLACE')
            groups.setdefault("*", []).append(o)
# ---------------------------------------------------------------- more shapes
def skin(rings, m, p=(0, 0, 0), rot=(0, 0, 0), seg=16, caps=True, smooth=True):
    """A body through ellipses: [(x, y, z, rx, rz)] or with a 6th value, a tilt about x in degrees. Bottom to top."""
    bm = bmesh.new(); R = []
    for r in rings:
        x, y, z, rx, rz = r[:5]; t = math.radians(r[5]) if len(r) > 5 else 0
        R.append([bm.verts.new((x+math.cos(a)*rx, y-math.sin(a)*rz*math.sin(t), z+math.sin(a)*rz*math.cos(t))) for a in [2*math.pi*k/seg for k in range(seg)]])
    for a, b in zip(R, R[1:]):
        for k in range(seg): bm.faces.new((a[k], b[k], b[(k+1) % seg], a[(k+1) % seg]))
    if caps: bm.faces.new(R[0]); bm.faces.new(R[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return emit(bm, m, xf(p, rot), smooth)
def loft(outlines, m, p=(0, 0, 0), rot=(0, 0, 0), caps=True, smooth=True):
    """A body through any outlines with the same number of points: [[(x,y,z), ...], ...]."""
    bm = bmesh.new(); R = [[bm.verts.new(q) for q in o] for o in outlines]; n = len(R[0])
    for a, b in zip(R, R[1:]):
        for k in range(n): bm.faces.new((a[k], b[k], b[(k+1) % n], a[(k+1) % n]))
    if caps: bm.faces.new(R[0]); bm.faces.new(R[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return emit(bm, m, xf(p, rot), smooth)
def sheet(f, nu, nv, m, p=(0, 0, 0), rot=(0, 0, 0), thick=.0, smooth=True, uv=True, closed=False):
    """A surface f(u, v) -> (x, y, z) for u, v in 0..1, two-sided if thick. Takes a decal upright."""
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("src"); G = []
    for j in range(nv+1): G.append([bm.verts.new(f(i/nu, j/nv)) for i in range(nu+(0 if closed else 1))])
    q = []
    for j in range(nv):
        for i in range(nu):
            i2 = (i+1) % len(G[0]); F = bm.faces.new((G[j][i], G[j][i2], G[j+1][i2], G[j+1][i])); q.append(F)
            for l, c in zip(F.loops, ((i, j), (i+1, j), (i+1, j+1), (i, j+1))): l[uvl].uv = (c[0]/nu, c[1]/nv)
    if thick:
        bm.normal_update(); r = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=thick)
    return emit(bm, m, xf(p, rot), smooth)
def patch(pts, p, m, rot=(0, 0, 0), bulge=0.0, z=0.0):
    """A flat outline facing +z that takes a decal over its own bounding box and swells toward the viewer."""
    x0, x1 = min(q[0] for q in pts), max(q[0] for q in pts); y0, y1 = min(q[1] for q in pts), max(q[1] for q in pts); cx, cy = (x0+x1)/2, (y0+y1)/2
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("src"); n = len(pts); R = []
    for k, h in ((1.0, 0), (.72, .62), (.38, .92)): R.append([bm.verts.new((cx+(x-cx)*k, cy+(y-cy)*k, z+bulge*h)) for x, y in pts])
    c = bm.verts.new((cx, cy, z+bulge)); F = []
    for a, b in zip(R, R[1:]): F += [bm.faces.new((a[k], a[(k+1) % n], b[(k+1) % n], b[k])) for k in range(n)]
    F += [bm.faces.new((R[-1][k], R[-1][(k+1) % n], c)) for k in range(n)]
    for f in F:
        for l in f.loops: l[uvl].uv = ((l.vert.co.x-x0)/(x1-x0), (l.vert.co.y-y0)/(y1-y0))
    if F[0].normal.z < 0: pass
    bm.normal_update()
    if sum(f.normal.z for f in F) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return emit(bm, m, xf(p, rot), True)
def almond(w, h, cut=0.0, n=16, tip=.55):
    """An eye's outline. cut > 0 slices the inner (left, -x) top down: angry; mirror it for the other eye."""
    P = []
    for k in range(n):
        a = 2*math.pi*k/n; x = math.cos(a); y = math.copysign(abs(math.sin(a))**(1.0+tip*abs(x)), math.sin(a)); P.append((x*w/2, y*h/2-(max(0, y)*cut*h/2*(1-x)*.7)))
    return P
def eye(p, w, h, art, side=1, cut=.45, rot=(0, 0, 0), glow=.6, bulge=None, rim="#17121a", lid=None, tip=.35, brow=0):
    """A painted eye: dark rim, the picture, and a lid. side -1 is the one on the viewer's left."""
    k = side; P = [(x*k, y) for x, y in almond(w, h, cut, tip=tip)]; O = [(x*k*1.0, y) for x, y in almond(w*1.22, h*1.3, cut, tip=tip)]
    b = w*.16 if bulge is None else bulge
    with at(p, rot):
        patch(O, (0, h*.03, 0), mat(rim), bulge=b*.7); patch(P, (0, 0, b*.18), img(art, glow), bulge=b)
        if lid:      # a heavy upper lid that follows the cut
            top = [q for q in almond(w*1.25, h*1.3, cut, n=24, tip=tip) if q[1] > h*.02 or q[1] > -h*.1 and cut > .6]; top = sorted(((x*k, y) for x, y in top), key=lambda q: q[0])
            tube([(x, y+h*.04, b*.55*(1-(2*x/(w*1.4))**2)+b*.1) for x, y in top], [w*(.045+.075*math.sin(math.pi*i/(len(top)-1))) for i in range(len(top))], lid if not isinstance(lid, str) else mat(lid), 6)
def spike(p, d, r, l, m, seg=5, bend=(0, 0, 0)):
    """A tuft or horn from p along d."""
    p = Vector(p); d = Vector(d).normalized(); b = Vector(bend); return tube([p-d*r*.6, p+d*l*.35+b*l*.12, p+d*l*.72+b*l*.45, p+d*l+b*l], [r*.95, r, r*.55, r*.04], m, seg)
def fuzz(points, m, r, l, seed=1, jitter=.5, droop=.35, seg=4):
    """Tufts of fluff: [(point, normal)]. m: one material or a list."""
    q = random.Random(seed); ms = m if isinstance(m, list) else [m]
    for p, n in points:
        n = Vector(n).normalized(); j = Vector((q.uniform(-1, 1), q.uniform(-1, 1), q.uniform(-1, 1)))*jitter; k = q.uniform(.7, 1.3)
        spike(p, n+j, r*k, l*k, q.choice(ms), seg, (j.x*.2, -droop, j.z*.2))
def around(c, r, n, seed=1, k=(1, 1, 1), lo=-1.0, hi=1.0, front=None):
    """n points and normals spread over an ellipsoid, optionally only a band of heights; front: skip those facing +z past it."""
    out = []; c = Vector(c)
    for i in range(n):
        y = lo+(hi-lo)*(i+.5)/n; a = i*2.399963+seed; s = math.sqrt(max(0, 1-y*y)); d = Vector((math.cos(a)*s, y, math.sin(a)*s))
        if front is not None and d.z > front: continue
        out.append((c+Vector((d.x*k[0], d.y*k[1], d.z*k[2]))*r, (d.x/k[0], d.y/k[1], d.z/k[2])))
    return out
def seam(pts, m, n=8, l=.03, r=.004):
    """Stitches across a line."""
    P = [Vector(q) for q in pts]; tot = sum((b-a).length for a, b in zip(P, P[1:]))
    for i in range(n):
        s = tot*(i+.5)/n
        for a, b in zip(P, P[1:]):
            d = (b-a).length
            if s <= d: c = a+(b-a)*(s/d); t = (b-a).normalized(); u = t.cross(Vector((0, 0, 1))); u = u.normalized() if u.length > .1 else Vector((1, 0, 0)); u = u*l*.5+t*l*(.25 if i % 2 else -.25); tube([c-u, c+u], r, m, 4); break
            s -= d
def screw(p, r, rot=(0, 0, 0), m=None):
    with at(p, rot): cyl(r, r*.5, (0, 0, 0), m or mat("#c0913f", "metal"), 10, r2=r*.8, rot=(90, 0, 0)); box((r*1.4, r*.22, r*.12), (0, 0, r*.28), mat("#3a2a1c"), (0, 0, 35), 0)
def glove(p, rot, m, k=1.0, side=1, fingers=4, curl=20, spread=9, thumb=True, cuff=None, seg=6, flat_=False):
    """A mitt with fingers pointing -y (hanging). side: +1 for the hand on +x."""
    with at(p, rot, k):
        ball(.075, (0, -.075, 0), m, (.95, 1.15, .55), seg=12, rings=8)
        for i in range(fingers):
            t = (i-(fingers-1)/2); x = t*.13/max(fingers, 3); a = math.radians(t*spread); c = math.radians(curl); L_ = .105*(1-.1*abs(t)); q = Vector((x, -.13, 0)); pts = [q]
            for j in range(3): q = q+Vector((math.sin(a)*math.cos(c*j), -math.cos(a)*math.cos(c*j), math.sin(c*j)))*L_*(.42 if j == 0 else .33); pts.append(q)
            r = .062/max(fingers, 3)*1.55; tube(pts+[pts[-1]+(pts[-1]-pts[-2])*.18], [r*1.02, r*1.08, r, r*.92, r*.45], m, seg)
        if thumb: tube([(-side*.045, -.04, .015), (-side*.1, -.075, .035), (-side*.115, -.13, .05), (-side*.112, -.15, .055)], [.026, .028, .023, .01], m, seg)
        if cuff: lathe([(.05, 0), (.066, .0), (.07, .05), (.052, .055)], (0, -.02, 0), cuff, 12)
def boot(p, m, sole, k=1.0, rot=(0, 0, 0), L_=.2, h=.12):
    """A shoe under an ankle at p (the floor is h below it)."""
    with at(p, rot, k):
        skin([(0, -h+.022, .055, .05, L_*.55), (0, -h+.045, .055, .052, L_*.55), (0, -h+.075, .035, .049, L_*.42), (0, -.01, .0, .043, .052), (0, .04, 0, .046, .054)], m, seg=14)
        skin([(0, -h, .055, .054, L_*.575), (0, -h+.026, .055, .054, L_*.575)], sole, seg=14, smooth=False)
def buttons(pts, r=.014, m=None):
    for p in pts: ball(r, p, m or mat("#c0913f", "metal"), (1, 1, .55), seg=8, rings=5)
def paper(w, h, p, m, rot=(0, 0, 0), curl=.0, thick=.004, nu=4, nv=5):
    """A sheet that curls: curl bends its bottom toward the viewer."""
    return sheet(lambda u, v: ((u-.5)*w, (v-.5)*h, curl*h*((1-v)**2)+curl*.3*h*(2*u-1)**2), nu, nv, m, p, rot, thick)
# ---------------------------------------------------------------- clips
def clip(name, length, tracks, loop=False):
    """tracks: {bone: [(t, dict(r=(x,y,z) degrees, p=(x,y,z) offset, s=scale)), ...] or a function of t}."""
    clips[name] = (length, loop, tracks)
def _ease(f): return f*f*(3-2*f)
def _val(track, t):
    if callable(track): d = track(t)
    else:
        if t <= track[0][0]: d = track[0][1]
        elif t >= track[-1][0]: d = track[-1][1]
        else:
            for a, b in zip(track, track[1:]):
                if a[0] <= t <= b[0]:
                    f = (t-a[0])/max(b[0]-a[0], 1e-6); how = b[2] if len(b) > 2 else "s"
                    f = {"s": _ease(f), "in": f*f*f, "out": 1-(1-f)**3, "lin": f, "back": 1+2.7*(f-1)**3+1.7*(f-1)**2, "hold": 0 if f < 1 else 1}[how]
                    A, B = _full(a[1]), _full(b[1]); return tuple(np.array(x)+(np.array(y)-np.array(x))*f for x, y in zip(A, B))
    return tuple(np.array(x, float) for x in _full(d))
def _full(d):
    s = d.get("s", 1.0); return d.get("r", (0, 0, 0)), d.get("p", (0, 0, 0)), s if hasattr(s, "__len__") else (s, s, s)
def _quat(r): return (Matrix.Rotation(math.radians(r[1]), 4, 'Y') @ Matrix.Rotation(math.radians(r[0]), 4, 'X') @ Matrix.Rotation(math.radians(r[2]), 4, 'Z')).to_quaternion()
def sample(track, length, parent_off):
    n = max(2, int(round(length*FPS))+1); T = np.linspace(0, length, n); R, P, S = [], [], []; last = None
    for t in T:
        r, p, s = _val(track, float(t)); q = _quat(r)
        if last is not None and q.dot(last) < 0: q.negate()
        last = q; R.append((q.x, q.y, q.z, q.w)); P.append(tuple(parent_off[i]+p[i] for i in range(3))); S.append(tuple(max(1e-3, x) for x in s))
    return T, R, P, S
def _thin(T, V, eps):
    """Drops keys a straight line already gives."""
    T = np.asarray(T, np.float32); V = np.asarray(V, np.float32)
    if np.abs(V-V[0]).max() < eps: return T[:1], V[:1]
    keep = [0]; k = 0
    while k < len(T)-1:
        j = k+1
        while j+1 < len(T):
            f = ((T[k+1:j+1]-T[k])/(T[j+1]-T[k]))[:, None]
            if np.abs(V[k]+(V[j+1]-V[k])*f-V[k+1:j+1]).max() > eps: break
            j += 1
        keep.append(j); k = j
    return T[keep], V[keep]
# ---------------------------------------------------------------- finishing
def finish():
    """Everything into one mesh with vertex groups, in Blender."""
    names = {b[0] for b in bones}; obs = []
    for g, l in groups.items():
        for o in l:
            if g != "*":
                assert g in names, "no bone called %s" % g
                o.vertex_groups.new(name=g).add(range(len(o.data.vertices)), 1.0, 'REPLACE')
            obs.append(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = "foe"; return o
def world():
    """Studio light with no direction: bright from above, dim from below, so the paint keeps its folds wherever it turns."""
    w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True; nt = w.node_tree; nt.nodes.clear(); N = nt.nodes.new
    g = N("ShaderNodeTexCoord"); s = N("ShaderNodeSeparateXYZ"); r = N("ShaderNodeMapRange"); r.inputs[1].default_value = -1; r.inputs[2].default_value = 1; r.inputs[3].default_value = .55; r.inputs[4].default_value = 1.3
    b = N("ShaderNodeBackground"); o = N("ShaderNodeOutputWorld"); nt.links.new(g.outputs["Generated"], s.inputs[0]); nt.links.new(s.outputs[2], r.inputs[0]); nt.links.new(r.outputs[0], b.inputs[1]); nt.links.new(b.outputs[0], o.inputs[0])
def edge_mat(r):
    m = bpy.data.materials.new("edge"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes.new; K = nt.links.new
    b = N("ShaderNodeBevel"); b.samples = 6; b.inputs[0].default_value = r; g = N("ShaderNodeNewGeometry"); d = N("ShaderNodeVectorMath"); d.operation = 'DOT_PRODUCT'; e = N("ShaderNodeEmission"); o = N("ShaderNodeOutputMaterial")
    K(b.outputs[0], d.inputs[0]); K(g.outputs["Normal"], d.inputs[1]); K(d.outputs["Value"], e.inputs[0]); K(e.outputs[0], o.inputs[0]); return m
def bake_foe(o, size, spp=48, wear=1.0, exposure=1.0):
    import cv2
    world(); sc = bpy.context.scene; sc.render.engine = 'CYCLES'; c = sc.cycles; c.device = 'CPU'; c.use_adaptive_sampling = False; c.max_bounces = 2; c.diffuse_bounces = 2; c.glossy_bounces = 0; c.use_denoising = False
    sc.render.bake.margin = 0; o.data.uv_layers.active = o.data.uv_layers["bake"]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    def one(sz, kind, flt, s):
        im = bpy.data.images.new("b", sz, sz, float_buffer=True, alpha=True); im.generated_color = (0, 0, 0, 0)
        for m in o.data.materials: q = m.node_tree.nodes.get("BAKE") or m.node_tree.nodes.new("ShaderNodeTexImage"); q.name = "BAKE"; q.image = im; m.node_tree.nodes.active = q
        c.samples = s; bpy.ops.object.bake(type=kind, **({"pass_filter": flt} if flt else {})); a = np.empty(sz*sz*4, dtype=np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); a = a.reshape(sz, sz, 4)[::-1]
        return fill(a[..., :3].copy(), (a[..., 3] > .5).astype(np.float32))
    for m in o.data.materials:      # a glowing part keeps its own colour in the picture; how much it glows is in the vertices
        for q in m.node_tree.nodes:
            if q.type == 'EMISSION': q.inputs[1].default_value = 1.0
    paint = one(size, 'DIFFUSE', {'COLOR'}, 4); em = one(size, 'EMIT', None, 2)
    li = one(size//2, 'DIFFUSE', {'DIRECT', 'INDIRECT'}, spp); li = clean(li, "%s/dn_%d.exr" % (os.environ["DEC"], os.getpid())); li = cv2.resize(li, (size, size), interpolation=cv2.INTER_CUBIC).mean(-1)
    old = [m for m in o.data.materials]; e = edge_mat(.018*META.get("h", 1.5)**.5)
    for k in range(len(old)): o.data.materials[k] = e
    ed = one(size, 'EMIT', None, 6).mean(-1)
    for k, m in enumerate(old): o.data.materials[k] = m
    ed = np.clip((1-cv2.GaussianBlur(ed, (0, 0), .8))*2.6, 0, 1); li = np.clip(li, 0, 1.25)
    lum = np.clip(li, 0, 1.0); shade = .3+.7*lum**.9      # never black: a jaw or a cover that is shut here opens in a clip
    tint = np.stack([shade**.86, shade, shade**1.08], -1)      # folds go warm brown, not grey
    a = paint*tint; up = np.clip((lum-.5)/.3, 0, 1)*ed*wear; a = a*(1+.5*up[..., None])+up[..., None]*.035*np.array([1, .9, .75]); a *= (1-.45*ed*np.clip((.55-lum)/.3, 0, 1))[..., None]
    return np.clip(a*exposure, 0, 1)+em
def tone(a, path, size=None):
    import cv2; from PIL import Image
    x = np.clip(a, 0, None); hi = x > .7; x[hi] = .7+.3*(1-np.exp(-(x[hi]-.7)/.3)); s = np.where(x <= .0031308, x*12.92, 1.055*np.power(np.maximum(x, 1e-6), 1/2.4)-.055); g = s.mean(-1, keepdims=True); s = np.clip(g+(s-g)*1.06, 0, 1)
    im = Image.fromarray((s*255+.5).astype(np.uint8)); im.save(path, quality=90, method=4)
def pack_mesh(o, layer):
    me = o.data; me.calc_loop_triangles(); n = len(me.loops); nrm = np.empty(n*3, np.float32); me.corner_normals.foreach_get("vector", nrm); nrm = nrm.reshape(-1, 3)
    uv = np.empty(n*2, np.float32); me.uv_layers[layer].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2); vi = np.empty(n, np.int32); me.loops.foreach_get("vertex_index", vi)
    co = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); idx = {b[0]: k for k, b in enumerate(bones)}; vg = [idx[g.name] for g in o.vertex_groups]
    J = np.zeros((len(co), 4), np.uint8); W = np.zeros((len(co), 4), np.float32); lit = np.zeros(len(co), np.float32); hot = {idx[b] for b in META.get("hot", [])}
    for v in me.vertices:
        l = sorted(((g.weight, vg[g.group]) for g in v.groups), reverse=True)[:4]; t = sum(x for x, _ in l) or 1
        for k, (x, b) in enumerate(l): J[v.index, k] = b; W[v.index, k] = x/t
        if hot and l and l[0][1] in hot: lit[v.index] = 1.6
    glow = np.zeros(n, np.float32)
    if layer == "bake":
        gl = [float(m.name.split("|")[2]) for m in me.materials]
        for f in me.polygons: glow[f.loop_start:f.loop_start+f.loop_total] = gl[f.material_index]
    else: glow = lit[vi]
    g2 = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], -1)
    full = np.concatenate([g2(co)[vi], g2(nrm), uv*[1, -1]+[0, 1], glow[:, None], J[vi], W[vi]], 1).astype(np.float32); u, inv = np.unique(np.round(full, 5), axis=0, return_inverse=True); inv = inv.reshape(-1)
    tri = np.empty(len(me.loop_triangles)*3, np.int32); me.loop_triangles.foreach_get("loops", tri); return u, inv[tri]
def write_glb(o, path):
    """Our own small GLB writer: positions, normals, UVs, glow (vertex colour red), joints, weights, and the clips."""
    blob = bytearray(); views, acc = [], []; idx = {b[0]: k for k, b in enumerate(bones)}
    def put(a, typ, comp, target=None, mm=False, norm=False):
        while len(blob) % 4: blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, **({"target": target} if target else {})}); blob.extend(a.tobytes())
        d = {"bufferView": len(views)-1, "componentType": comp, "count": len(a), "type": typ, **({"normalized": True} if norm else {})}
        if mm: d["min"], d["max"] = np.atleast_2d(a.reshape(len(a), -1)).min(0).tolist(), np.atleast_2d(a.reshape(len(a), -1)).max(0).tolist()
        acc.append(d); return len(acc)-1
    F, U8 = 5126, 5121; meshes = []; nv = nt = 0
    for name, ob, layer in [("body", o, "bake")]+[("whole", w, "src") for w in whole]:
        u, ix = pack_mesh(ob, layer); nv += len(u); nt += len(ix)//3; ix = ix.astype(np.uint16 if len(u) < 65536 else np.uint32); col = np.zeros((len(u), 4), np.uint8); col[:, 0] = np.clip(u[:, 8]/4*255, 0, 255); col[:, 3] = 255
        w8 = np.round(u[:, 13:17]*255).astype(np.int32); w8[:, 0] += 255-w8.sum(1)
        at_ = {"POSITION": put(u[:, :3].astype(np.float32), "VEC3", F, 34962, True), "NORMAL": put(u[:, 3:6].astype(np.float32), "VEC3", F, 34962), "TEXCOORD_0": put(u[:, 6:8].astype(np.float32), "VEC2", F, 34962), "COLOR_0": put(col, "VEC4", U8, 34962, norm=True), "JOINTS_0": put(u[:, 9:13].astype(np.uint8), "VEC4", U8, 34962), "WEIGHTS_0": put(w8.astype(np.uint8), "VEC4", U8, 34962, norm=True)}
        meshes.append({"name": name, "primitives": [{"attributes": at_, "indices": put(ix, "SCALAR", 5123 if ix.dtype == np.uint16 else 5125, 34963)}]})
    ib = np.zeros((len(bones), 16), np.float32)
    for k, (_, _, p) in enumerate(bones): ib[k] = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -p.x, -p.y, -p.z, 1]
    ibm = put(ib, "MAT4", F); nodes = []; off = {}
    for b, par, p in bones: off[b] = p-(pivot(par) if par else Vector()); nodes.append({"name": b, "translation": list(off[b]), "children": [idx[c[0]] for c in bones if c[1] == b]})
    for d in nodes:
        if not d["children"]: del d["children"]
    roots = [idx[b[0]] for b in bones if not b[1]]; skins_at = len(nodes)
    for q, m in enumerate(meshes): nodes.append({"name": m["name"], "mesh": q, "skin": 0})
    anims = []
    for cn, (length, loop, tracks) in clips.items():
        ch, sm = [], []
        assert set(tracks) <= set(idx), "%s moves bones it has not got: %s" % (cn, set(tracks)-set(idx))
        for b, par, p in bones:
            T, R, P, S = sample(tracks.get(b, [(0, {})]), length, off[b])
            for V, path_, typ, eps in ((R, "rotation", "VEC4", 6e-4), (P, "translation", "VEC3", 6e-4), (S, "scale", "VEC3", 2e-3)):
                t2, v2 = _thin(T, V, eps); rest = {"rotation": (0, 0, 0, 1), "translation": tuple(off[b]), "scale": (1, 1, 1)}[path_]
                if len(t2) == 1 and np.abs(v2[0]-np.array(rest)).max() < eps and path_ != "rotation": continue
                if len(t2) == 1: t2 = np.array([0, length], np.float32); v2 = np.repeat(v2, 2, 0)
                sm.append({"input": put(t2.astype(np.float32), "SCALAR", F, None, True), "output": put(v2.astype(np.float32), typ, F), "interpolation": "LINEAR"}); ch.append({"sampler": len(sm)-1, "target": {"node": idx[b], "path": path_}})
        anims.append({"name": cn, "channels": ch, "samplers": sm})
    while len(blob) % 4: blob.append(0)
    js = {"asset": {"version": "2.0", "generator": "tools/foes"}, "scene": 0, "scenes": [{"nodes": roots+list(range(skins_at, len(nodes)))}], "nodes": nodes, "meshes": meshes,
        "skins": [{"inverseBindMatrices": ibm, "joints": list(range(len(bones))), "skeleton": roots[0]}], "animations": anims, "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": acc}
    j = json.dumps(js, separators=(",", ":")).encode(); j += b" "*(-len(j) % 4)
    with open(path, "wb") as f: f.write(struct.pack("<III", 0x46546C67, 2, 28+len(j)+len(blob))+struct.pack("<II", len(j), 0x4E4F534A)+j+struct.pack("<II", len(blob), 0x004E4942)+bytes(blob))
    return nv, nt
# ---------------------------------------------------------------- stock moves
## Timing the game counts on: an attack lands at 0.34 s, a cast at 0.38 s. "down" is held until they stand up.
def wob(a, f, ph=0.0): return lambda t: a*math.sin(2*math.pi*f*t+ph)
def tip(r, c, k=1.0, extra=(0, 0, 0)):
    """Turn by r (degrees) round the point c instead of the bone's own pivot (the pivot at the floor's middle)."""
    m = _quat(tuple(x*k for x in r)).to_matrix(); c = Vector(c); q = c-m @ c; return dict(r=tuple(x*k for x in r), p=(q.x+extra[0], q.y+extra[1], q.z+extra[2]))
def k(t, r=(0, 0, 0), p=(0, 0, 0), s=1.0, e="s"): return (t, dict(r=r, p=p, s=s), e)
def move(name, length, tracks, hold=False):
    """A one-off clip: every bone starts at rest and, unless held, is back at rest by the end."""
    out = {}
    for b, l in tracks.items():
        l = list(l) if not callable(l) else l
        if not callable(l):
            if l[0][0] > 0: l = [(0, {})]+l
            if l[-1][0] < length: l = l+[(length, dict(l[-1][1]) if hold else {})]
        out[b] = l
    clip(name, length, out)
def osc(T_, r=(0, 0, 0), p=(0, 0, 0), ph=0.0, s=0.0, base=(0, 0, 0)):
    """An idle sway: whole cycles only, so the loop has no seam."""
    def f(t): a = math.sin(2*math.pi*t/T_+ph); return dict(r=tuple(base[i]+r[i]*a for i in range(3)), p=tuple(x*a for x in p), s=(1-s*a*.6, 1+s*a, 1-s*a*.6))
    return f
def unfold(o, boost, margin):
    """One bake UV with the same texels everywhere, decals `boost` times more. Long thin rims would otherwise blow up and starve the rest."""
    old = list(o.data.materials); ks = [boost if "|img|" in m.name else 1.0 for m in old]; blank = bpy.data.materials.new("blank")
    for q in range(len(old)): o.data.materials[q] = blank      # Blender stretches UVs to suit whichever picture is active: one long ticket squashed the lot
    bpy.ops.object.select_all(action='DESELECT'); o.data.uv_layers.active = o.data.uv_layers.new(name="bake"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    me = o.data; uv = me.uv_layers["bake"].data; co = np.zeros(len(me.loops)*2); uv.foreach_get("uv", co); co = co.reshape(-1, 2)
    par = list(range(len(me.polygons)))      # islands: faces that share a UV corner
    def root(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    seen = {}
    for f in me.polygons:
        for l in f.loop_indices:
            key = (me.loops[l].vertex_index, round(co[l, 0], 5), round(co[l, 1], 5)); g = seen.setdefault(key, f.index); par[root(f.index)] = root(g)
    P3 = np.empty(len(me.vertices)*3); me.vertices.foreach_get("co", P3); P3 = P3.reshape(-1, 3); vi = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", vi); isl = {}
    for f in me.polygons: isl.setdefault(root(f.index), []).append(f)
    for fs in isl.values():
        L_ = [np.arange(f.loop_start, f.loop_start+f.loop_total) for f in fs]; A3 = sum(f.area for f in fs)
        def area2(): return sum(abs(np.dot(co[q, 0], np.roll(co[q, 1], 1))-np.dot(co[q, 1], np.roll(co[q, 0], 1)))/2 for q in L_)
        def even():      # by the length of the edges, so a metre is a metre
            e3 = sum(np.linalg.norm(P3[vi[q]]-np.roll(P3[vi[q]], 1, 0), axis=1).sum() for q in L_); e2 = sum(np.linalg.norm(co[q]-np.roll(co[q], 1, 0), axis=1).sum() for q in L_)
            for q in L_: co[q] *= e3/max(e2, 1e-9)
        even()
        if area2() < .5*A3:      # flattened edge-on (it happens): look at it from the front instead
            X = P3[vi[np.concatenate(L_)]]; X = X-X.mean(0); ax = np.linalg.svd(X.T @ X)[0]      # its two widest directions
            for q in L_: d = P3[vi[q]]; co[q, 0] = d @ ax[:, 0]; co[q, 1] = d @ ax[:, 1]
            even()
        for f, q in zip(fs, L_): co[q] *= ks[f.material_index]
    uv.foreach_set("uv", co.ravel()); pack(margin)
    if apart(o, ks): pack(margin)
    for q, m in enumerate(old): o.data.materials[q] = m
def apart(o, ks, S=4096):
    """setlib's split_overlaps, but a face given its own patch keeps the size its neighbours have."""
    import cv2
    me = o.data; uv = me.uv_layers["bake"].data; co = np.zeros(len(me.loops)*2); uv.foreach_get("uv", co); co = co.reshape(-1, 2); seen = np.zeros((S, S), np.uint8); bad = []; ratio = []
    for f in me.polygons:
        c = co[f.loop_start:f.loop_start+f.loop_total]; x, y = c[:, 0], c[:, 1]; ua = abs(np.dot(x, np.roll(y, 1))-np.dot(y, np.roll(x, 1)))/2
        if f.area > 1e-7: ratio.append(math.sqrt(ua/f.area)/ks[f.material_index])
        m = c.mean(0); q = ((m+(c-m)*.8)*S).astype(np.int32); x0, y0 = np.clip(q.min(0), 0, S-1); x1, y1 = q.max(0)+1; w = seen[y0:y1+1, x0:x1+1]
        if min(x1-x0, y1-y0) < 5: continue
        K = np.zeros(w.shape, np.uint8); cv2.fillPoly(K, [q-[x0, y0]], 1)
        if (w[K > 0]).sum() > max(2, .22*K.sum()): bad.append(f)
        else: w |= K
    r = float(np.median(ratio))
    for f in bad:
        nrm = f.normal; t = nrm.cross(Vector((0, 0, 1)) if abs(nrm.z) < .9 else Vector((1, 0, 0))).normalized(); b = nrm.cross(t); p0 = f.center; K = r*ks[f.material_index]; off = random.random()
        for l in f.loop_indices: d = me.vertices[me.loops[l].vertex_index].co-p0; co[l] = (d.dot(t)*K+off, d.dot(b)*K+off*.7)
    uv.foreach_set("uv", co.ravel()); return len(bad)
