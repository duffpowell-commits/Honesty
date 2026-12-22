"""The prologue's own things, the ones that move or get touched (Vig, Dec 22: "Detailed foxes clash with simpler props"):
the cabinet and its drawers, the printer and its stapler, the lunch table, the patties, the signs, the plan, the build
board, the IN tray, the Creep's tickets, and what the mess is made of. Each is one node about its own origin, exactly
where episode/stage.gd stood the boxes it replaces. They are lit alike, a long way apart, and share one texture."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import setlib
from props import *
from office import world
setlib.EDGE = .010
SPOT = {}
class spot:
    """One thing, on its own patch of floor. Its origin becomes the node's."""
    def __init__(s, n):
        k = len(SPOT); s.p = ((k % 6)*4.0-10, 0, (k//6)*4.0); SPOT[n] = s.p; s.g = grp(n); s.a = at(s.p)
    def __enter__(s): s.g.__enter__(); s.a.__enter__()
    def __exit__(s, *a): s.a.__exit__(); s.g.__exit__()
def rivets(pts, m, r=.011):
    for p in pts: ball(r, p, m, (1, 1, .6), seg=6, rings=4)
def frame(w, h, t, d, m, p=(0, 0, 0), bev=.008):
    """A raised border, facing +z."""
    with at(p):
        for s in (-1, 1): box((w, t, d), (0, s*(h-t)/2, 0), m, bev=bev); box((t, h-2*t, d), (s*(w-t)/2, 0, 0), m, bev=bev)
def cab():
    c = mat("#a5493a", "metal"); d = mat("#8a392d", "metal"); w = 1.25
    box((w+.03, .09, .98), (0, .045, 0), wood(DARK), bev=.02); box((w, .93, .5), (0, .555, -.25), c, bev=.02)
    for s in (-1, 1): box((.06, .93, .52), (s*(w/2-.03), .555, .23), c, bev=.012)
    box((w, .05, .52), (0, 1.0, .23), c, bev=.012)
    for y in (.36, .68): box((w-.1, .035, .06), (0, y, .45), d, bev=.008)
    box((w-.12, .86, .02), (0, .54, .0), mat("#1c1417"), bev=0)
    for s in (-1, 1):                    # the sides: a pressed panel, vents, rivets
        with at((s*w/2, .55, 0), (0, 90*s, 0)):
            frame(.86, .8, .035, .018, d, (0, 0, .004)); [box((.3, .016, .014), (.18*s, .22-k*.045, .006), mat("#3b1d1a"), bev=0) for k in range(5)]
            rivets([(x*.4, y*.37, .012) for x in (-1, 1) for y in (-1, 0, 1)], brass())
    with at((w/2, .55, 0), (0, 90, 0)):   # the side the room sees
        with at((-.17, -.02, .012), (0, 0, 5)): quad(.3, .38, (0, 0, 0), img("stamped2"), thick=.006); box((.13, .045, .004), (0, .19, .008), mat("#cdbf98"), (0, 0, -8), 0)
        quad(.62, .19, (.05, -.3, .016), img("tape_warn"), (0, 0, -4), .004); splat(.06, (.27, .02, .014), mat("#3a1512"), seed=4, drops=5)
def drawer(n):
    c = mat("#b04d3c", "metal"); d = mat("#8a392d", "metal"); b = brass()
    box((1.09, .27, .055), (0, 0, .028), c, bev=.014); frame(1.0, .2, .018, .012, d, (0, 0, .057), .004)
    with at((-.24, .012, .058)): frame(.34, .13, .016, .02, b, (0, 0, .006), .004); quad(.31, .1, (0, 0, .006), img("lab_"+n))
    with at((.22, 0, .06)):               # a cup pull, worn bright
        box((.34, .1, .01), (0, .0, .002), d, bev=.004); prism([(math.cos(math.pi+math.pi*k/8)*.13, math.sin(math.pi+math.pi*k/8)*.07) for k in range(9)][::1]+[(.13, .02), (-.13, .02)], .05, (0, 0, .025), b, bev=.01); rivets([(x*.15, .012, .0) for x in (-1, 1)], b, .012)
    rivets([(x*.51, y*.1, .057) for x in (-1, 1) for y in (-1, 1)], b, .009)
    m = mat("#33242a"); box((1.0, .02, .46), (0, -.11, -.25), m, bev=0); [box((.02, .19, .46), (s*.49, -.02, -.25), m, bev=0) for s in (-1, 1)]; box((1.0, .19, .02), (0, -.02, -.48), m, bev=0)
    q = random.Random(len(n)); cs = ("#d9b777", "#c98f5a", "#e6dabd", "#9fb0a2", "#d8a08a")     # hanging files, over full
    for k in range(9): z = -.05-k*.046; box((.94, .15+q.uniform(0, .05), .012), (q.uniform(-.01, .01), 0, z), mat(cs[k % 5]), (q.uniform(-7, 7), 0, q.uniform(-2, 2)), 0); box((.16, .05, .012), (-.36+(k*2 % 5)*.18, .1, z), mat(cs[(k+2) % 5]), bev=0)
def printer():
    """Beige, dented, older than anybody here, and very pleased with itself. Its slot is where the Creep's mouth goes."""
    m = mat("#cdbd97"); d = mat("#a8976f"); k = char(); W, D = 1.32, 1.02
    box((W, .12, D), (0, 1.08, 0), d, bev=.03); box((W-.04, .3, D-.05), (0, 1.27, -.01), m, bev=.034)
    prism([(-.5, 0), (.48, 0), (.48, .06), (.3, .16), (-.42, .19), (-.5, .15)], W-.08, (0, 1.41, 0), m, (0, -90, 0), .022)
    with at((0, 1.525, .335), (33, 0, 0)): box((.86, .02, .2), (0, .02, 0), mat("#2b3338"), bev=.006); box((.3, .006, .03), (-.2, .032, .05), mat("#8fa6ab"), (0, 14, 0), 0); frame(.92, .3, .022, .02, d, (0, 0, 0), .004) if False else None
    # the slot, its rollers, the sheet that started all this
    box((.94, .15, .04), (0, 1.335, .5), d, bev=.014); box((.86, .085, .05), (0, 1.335, .505), mat("#171218"), bev=0); [cyl(.02, .8, (0, y, .525), k, 10, rot=(0, 0, 90)) for y in (1.303, 1.367)]; [cyl(.027, .05, (x, 1.303, .525), mat("#5a5f66"), 10, rot=(0, 0, 90)) for x in (-.3, -.1, .1, .3)]
    # controls
    with at((.5, 1.21, .5)): box((.2, .1, .03), (0, 0, 0), k, bev=.01); quad(.15, .05, (0, .012, .017), img("lcd", 1.2))
    for i, c in enumerate(("#5fd08a", "#d9b33c", "#e23a24")): cyl(.022, .03, (-.54+i*.07, 1.2, .505), mat(c, glow=.9 if i == 0 else 0), 10, rot=(90, 0, 0), bev=.006)
    for s in (-1, 1):
        for j in range(6): box((.012, .018, .4), (s*(W/2-.018), 1.18+j*.034, -.12), mat("#5a4c36"), bev=0)
        with at((s*(W/2-.012), 1.29, .3), (0, 90*s, 0)): cyl(.055, .04, (0, 0, .01), k, 14, rot=(90, 0, 0), bev=.01); torus(.055, .008, (0, 0, .03), mat("#5a5f66"), (90, 0, 0), 14, 4)
    with at((W/2-.008, 1.24, -.12), (0, 90, 0)): quad(.26, .26, (-.12, .02, .022), img("note_fixed"), (0, 0, -7), .004)
    with at((.17, 1.215, .482), (0, 0, 4)): quad(.15, .15, (-.42, .19, .012), img("note_check"), thick=.003) if False else None
    # paper: a fan of it on the lid, and a curl of it out of the back
    q = random.Random(2)
    for j in range(7): quad(.44, .35, (q.uniform(-.02, .02)-.12, 1.612+j*.02, .06), img("peace") if j == 6 else mat("#efe6cf" if j % 2 else "#dccfac"), (-90, q.uniform(-9, 9), 0), .016)
    for j in range(7): a = j*.32; quad(.46, .09, (-.12, 1.52+math.sin(a)*.2, -.44-(1-math.cos(a))*.12), mat("#efe6cf" if j % 2 else "#d9e6cf"), (-90+math.degrees(a)*.8, 0, 0), .004)
def stapler():
    r = mat(RED, "metal"); s = mat("#a7abb2", "metal"); box((.5, .03, .15), (0, -.045, 0), char(), bev=.012); box((.46, .02, .07), (.0, -.02, 0), s, bev=.004)
    prism([(-.25, -.02), (.2, -.02), (.25, .02), (.22, .07), (.05, .095), (-.2, .08), (-.26, .04)], .13, (0, .0, 0), r, bev=.02); box((.03, .035, .08), (-.235, -.03, 0), s); box((.2, .012, .05), (.02, .096, 0), mat("#e06a58"), (0, 0, -5), 0)
def table():
    m = wood("#8f5e3b"); w = wood(WAL)
    lathe([(.09, .05), (.13, .08), (.13, .13), (.075, .18), (.06, .3), (.085, .42), (.1, .5), (.085, .58), (.055, .66), (.06, .8), (.12, .88), (.2, .925)], (0, 0, 0), w, 16)
    for k in range(4):
        with at((0, 0, 0), (0, 45+k*90, 0)): prism([(.06, .06), (.2, .11), (.34, .05), (.42, .0), (.42, .05), (.33, .13), (.2, .2), (.06, .2)], .075, (0, .012, 0), w, bev=.016); cyl(.036, .03, (.4, .015, 0), brass(), 8)
    lathe([(.3, .915), (.56, .93), (.6, .945), (.625, .962), (.63, .978), (.615, .992), (.585, .998), (.57, .99), (0, .99)], (0, 0, 0), m, 36); torus(.6, .009, (0, .996, 0), brass(), seg=36, sides=4)
    # a chipped enamel tray and its paper; ketchup nobody has opened
    e = mat("#e9e2d0"); lathe([(.0, .992), (.46, .992), (.5, .998), (.525, .1+.92), (.518, 1.026), (.49, 1.008), (.0, 1.006)], (0, 0, 0), e, 32); torus(.521, .007, (0, 1.024, 0), mat("#2d5a78"), seg=32, sides=4); quad(.84, .67, (0, 1.0085, -.02), img("gingham"), (-90, 3, 0), .002)
    with at((-.44, 1.0, -.3)): lathe([(.0, 0), (.042, 0), (.046, .02), (.046, .13), (.03, .17), (.016, .2), (.016, .225), (0, .225)], (0, 0, 0), mat("#b8281c"), 12); lathe([(.021, .215), (.021, .25), (.008, .27), (0, .27)], (0, 0, 0), mat("#efe6cf"), 10); lathe([(.047, .05), (.0475, .11)], (0, 0, 0), mat("#efe6cf"), 12)
    with at((.45, 1.0, -.27)): lathe([(0, 0), (.03, 0), (.034, .07), (.026, .085)], (0, 0, 0), mat("#d7dcd8"), 10); lathe([(.028, .083), (.028, .1), (.012, .115), (0, .115)], (0, 0, 0), mat("#a7abb2", "metal"), 10)
def patty(c, lo, hi, seed=5):
    """Hand pressed: a ragged edge, a crumbled top. `lo`/`hi`: the darkest and palest crumbs."""
    from mathutils import noise
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=30, v_segments=14, radius=1.0)
    for v in bm.verts:
        a = math.atan2(v.co.y, v.co.x); r = math.hypot(v.co.x, v.co.y); z = v.co.z; e = 1+.05*noise.noise((math.cos(a)*1.6, math.sin(a)*1.6, seed))+.028*noise.noise((math.cos(a)*6, math.sin(a)*6, seed+4))
        f = min(1, r**.45); y = math.copysign(abs(z)**.42, z)*.046; y += .008*noise.noise((v.co.x*5, v.co.y*5, z*2+seed)) if z > .1 else 0; v.co = (math.cos(a)*f*.192*e, y, math.sin(a)*f*.192*e)
    bm.normal_update(); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return emit(bm, crumb(c, lo, hi), Matrix.Identity(4), True)
def crumb(c, lo, hi):
    """Ground meat: a mottle at two sizes over the base colour."""
    key = f"{c}|crumb"
    if key in mats: return mats[key]
    m = mat(c); m2 = m.copy(); m2.name = key; mats[key] = m2; nt = m2.node_tree; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); src = b.inputs["Base Color"].links[0].from_socket; N = nt.nodes.new; L = nt.links.new; tc = N("ShaderNodeTexCoord")
    for sc, col, a, z in ((46, lo, .5, .6), (62, hi, .6, .68), (17, lo, .56, .72)):
        n = N("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = sc; n.inputs["Detail"].default_value = 3; L(tc.outputs["Object"], n.inputs[0]); r = N("ShaderNodeMapRange"); r.inputs[1].default_value = a; r.inputs[2].default_value = z; r.inputs[4].default_value = .75; L(n.outputs[0], r.inputs[0]); x = N("ShaderNodeMix"); x.data_type = 'RGBA'; L(r.outputs[0], x.inputs[0]); L(src, x.inputs[6]); x.inputs[7].default_value = (*lin(col), 1); src = x.outputs[2]
    L(src, b.inputs["Base Color"]); return m2
def shine():                               # wet light, the way Blitzo paints it: one long stroke and a dot
    w = mat("#fffaf2", glow=1.0, grain=0)
    with at((0, .05, 0)): tube([(-.12, .001, .03), (-.1, .004, -.03), (-.055, .006, -.08), (.01, .006, -.105)], [.004, .013, .014, .004], w, 6); ball(.012, (-.125, .001, .062), w, (1, .4, 1), seg=8, rings=5); tube([(.07, .003, .085), (.105, .002, .055)], [.004, .008], w, 6)
def lines():
    c = mat("#24130e")
    with at((0, .046, 0)):
        for k, L_ in ((-1, .115), (0, .15), (1, .115)):
            with at((k*.078, 0, 0), (0, 20, 0)): tube([(0, .001-abs(t)*.004, t*L_) for t in (-1, -.5, 0, .5, 1)], [.005, .014, .016, .014, .005], c, 6)
def card(n):
    with at((0, 0, 0)): quad(.46, .205, (0, 0, .0), img(n), thick=.01); box((.46, .205, .008), (0, 0, -.005), mat("#c9b384"), bev=.002); box((.5, .036, .06), (0, -.112, -.004), wood(WAL), bev=.01); [box((.03, .05, .026), (x*.17, -.088, .0), brass(), bev=.006) for x in (-1, 1)]
def plan(): quad(.36, .26, (0, .006, 0), img("plan"), (-90, 0, 0), .004); [ball(.011, (x*.16, .014, -.11), mat(RED), seg=7, rings=4) for x in (-1, 1)]
def slate():
    m = wood(OAK); w = wood(WAL, True); b = brass()
    for s in (-1, 1): box((.09, 2.5, .08), (s*1.29, 1.27, -.07), w, bev=.016); box((.1, .07, .84), (s*1.29, .1, -.07), wood(WAL), bev=.02); [cyl(.05, .035, (s*1.29, .05, z), char(), 12, rot=(0, 0, 90), bev=.008) for z in (-.44, .3)]; [box((.05, .5, .05), (s*1.29, .3, -.07+k*.16), w, (k*32, 0, 0), .01) for k in (-1, 1)]
    box((2.52, 1.94, .03), (0, 1.5, .02), mat("#20242c"), bev=0); quad(2.5, 1.9, (0, 1.5, .044), img("slate")); frame(2.72, 2.12, .11, .09, m, (0, 1.5, .02), .02); frame(2.54, 1.94, .025, .1, wood(DARK), (0, 1.5, .02), .006)
    for x in (-1, 1):
        for y in (-1, 1): prism([(0, 0), (.17, 0), (.17, .035), (.035, .17), (0, .17)] if x*y > 0 else [(0, 0), (0, .17), (-.035, .17), (-.17, .035), (-.17, 0)], .012, (-x*1.355 if True else 0, 1.5-1.055 if y > 0 else 1.5+1.055, .07), b, (0, 0, 0 if (x > 0 and y > 0) or (x < 0 and y > 0) else 180), .003)
    for c in range(4): y = 1.94-c*.39; torus(.155, .02, (-1.02, y, .055), b, (90, 0, 0), 20, 6); cyl(.15, .02, (-1.02, y, .046), mat("#141018"), 20, rot=(90, 0, 0)); rivets([(-1.02+math.cos(a)*.155, y+math.sin(a)*.155, .075) for a in (.8, 2.36, 3.93, 5.5)], char(), .009)
    box((1.5, .035, .12), (.1, .5, .11), m, bev=.008); box((1.5, .03, .02), (.1, .525, .165), m, bev=.006); box((.24, .06, .08), (-.3, .55, .11), wood(DARK), (0, 6, 0), .008); box((.23, .025, .078), (-.3, .52, .11), mat("#cfc9ba", "cloth"), (0, 6, 0), 0); [cyl(.013, l, (x, .533, .1+z), mat(c), 8, rot=(0, r, 90)) for x, z, l, r, c in ((.1, 0, .12, 8, "#efe9da"), (.28, .02, .08, -14, "#e0897a"), (.42, -.01, .1, 20, "#efe9da"))]
def mark():                                # the frame round the studio's mark, with its own picture light
    m = wood(WAL); b = brass(); box((.86, .86, .035), (0, 0, 0), wood(DARK), bev=0); frame(.94, .94, .085, .075, m, (0, 0, .015), .018); frame(.79, .79, .02, .08, b, (0, 0, .012), .004)
    for x in (-1, 1):
        for y in (-1, 1): box((.1, .1, .02), (x*.43, y*.43, .05), b, (0, 0, 45), .006)
    [tube([(x*.09, .46, .0), (x*.09, .56, .05), (x*.09, .56, .14)], .009, b, 5) for x in (-1, 1)]; cyl(.026, .42, (0, .56, .15), b, 10, rot=(0, 0, 90)); box((.36, .006, .02), (0, .537, .15), mat("#ffe2a8", glow=4), bev=0)
def tray(top):
    m = wood("#9a6a45"); w = wood(WAL)
    for k in range(4): box((1.84, .05, .158), (0, top-.03, -.245+k*.163), m, bev=.008)
    box((1.92, .22, .045), (0, top+.07, -.335), w, bev=.014); box((1.92, .06, .045), (0, top+.005, .335), w, bev=.014)
    for s in (-1, 1): prism([(-.32, -.1), (.32, -.1), (.32, .02), (.1, .06), (-.32, .12)], .045, (s*.94, top+.05, 0), w, (0, 90 if s > 0 else 90, 0), .012); [box((.075, top-.05, .075), (s*.85, (top-.05)/2, z), w, bev=.014) for z in (-.26, .26)]; rivets([(s*.85, top+.005, .362), (s*.6, top+.005, .362)], brass(), .014)
    box((1.6, .04, .4), (0, .14, 0), m, bev=.01); [box((.3, .05+.03*k, .24), (-.5+k*.45, .19+.015*k, 0), mat(("#d9b777", "#c98f5a", "#cdbd97")[k]), (0, (-8, 5, 12)[k], 0), .006) for k in range(3)]
    quad(.4, .23, (0, top-.17, .352), img("in_card"), thick=.01); [tube([(x*.14, top-.02, .35), (x*.14, top-.06, .362)], .006, brass(), 4) for x in (-1, 1)]
def ticket(): quad(1.06, .51, (0, 0, .002), img("ticket"), thick=.008); box((1.06, .51, .008), (0, 0, -.004), mat("#c9b384"), bev=0); box((.22, .07, .003), (.32, .255, .012), mat("#d9d2b8"), (0, 0, -7), 0)
def sheet(k):                              # a dropped page: one corner up, one crease
    n, W, H = 5, .3, .4; bm = bmesh.new(); uv = bm.loops.layers.uv.new("src"); V = [[bm.verts.new(((x/(n-1)-.5)*W, .006+.05*max(0, x/(n-1)+y/(n-1)-1.35)**1.3+.007*math.sin(x*1.9+k)*math.cos(y*1.3), (.5-y/(n-1))*H)) for x in range(n)] for y in range(n)]
    for y in range(n-1):
        for x in range(n-1):
            f = bm.faces.new((V[y][x], V[y][x+1], V[y+1][x+1], V[y+1][x]))
            for l, (a, b) in zip(f.loops, ((x, y), (x+1, y), (x+1, y+1), (x, y+1))): l[uv].uv = (a/(n-1), b/(n-1))
    emit(bm, img(f"floor{k}"), Matrix.Identity(4), False)
def junk(k):
    if k == 0: bm_ball(.12, (0, 0, 0), 3); bm_ball(.07, (.1, -.03, .09), 6)
    if k == 1:
        with at((0, -.1, 0), k=1.7): mug((0, 0, 0), "#3f5a66")
        prism([(-.05, -.03), (.04, -.04), (.02, .05)], .014, (.13, -.09, .06), mat("#3f5a66"), (80, 20, 0))
    if k == 2:
        with at((0, -.06, 0), (0, 0, 0), 1.15): tape(.12, "#a3a6aa", .09)
    if k == 3:
        with at((0, -.08, 0), k=1.15): duck((0, 0, 0))
TOP = float(os.environ.get("INBOX_TOP", 1.05))
def build():
    reset(); SPOT.clear()
    with spot("cab"): cab()
    for k, n in enumerate(("later", "no", "misc")):
        with spot(f"drawer{k}"): drawer(n)
    with spot("printer"): printer()
    with spot("stapler"): stapler()
    with spot("table"): table()
    for n, c, lo, hi in (("patty_gray", "#8d8784", "#5f5856", "#b9b1ab"), ("patty_raw", "#c25a58", "#8f3238", "#eeb4a6"), ("patty_cooked", "#7d4526", "#3f2014", "#b27443")):
        with spot(n): patty(c, lo, hi)
    with spot("shine"): shine()
    with spot("lines"): lines()
    for k in (0, 1):
        with spot(f"card{k}"): card(f"card{k}")
    with spot("plan"): plan()
    with spot("slate"): slate()
    with spot("mark"): mark()
    with spot("tray"): tray(TOP)
    with spot("ticket"): ticket()
    for k in range(3):
        with spot(f"sheet{k}"): sheet(k)
    for k in range(3):
        with spot(f"sticky{k}"): quad(.24, .24, (0, 0, .004), img(f"sticky{k}"), thick=.003)
    for k in range(4):
        with spot(f"junk{k}"): junk(k)
    PIVOT.update(SPOT); world("#d8cdbd", .62)
    for n, (e, rot, col) in {"key": (2.3, (-52, 28, 0), "#fff0d8"), "side": (.75, (-20, -65, 0), "#cfe0f2")}.items():
        d = bpy.data.lights.new(n, 'SUN'); d.energy = e; d.color = lin(col); d.angle = .35; o = bpy.data.objects.new(n, d); v = Matrix.Rotation(math.radians(rot[1]), 3, 'Y') @ Matrix.Rotation(math.radians(rot[0]), 3, 'X') @ Vector((0, 0, -1)); o.rotation_euler = (CONV.to_3x3() @ v).to_track_quat('-Z', 'Y').to_euler(); bpy.context.scene.collection.objects.link(o)
PIVOT = {}
NAMES = ["cab", "drawer0", "drawer1", "drawer2", "printer", "stapler", "table", "patty_gray", "patty_raw", "patty_cooked", "shine", "lines", "card0", "card1", "plan", "slate", "mark", "tray", "ticket", "sheet0", "sheet1", "sheet2", "sticky0", "sticky1", "sticky2", "junk0", "junk1", "junk2", "junk3"]
SETS = {"play": (2048, NAMES, 1.6)}
DENS = lambda n: 2.2 if "crumb" in n else (.45 if n.startswith(("#1c1417", "#33242a", "#20242c")) else 1.0)
