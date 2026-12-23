"""The five places the story and the field map show. Fights don't happen here; they happen in the studio.
Each place has the crew's camp in it: one thing from every fox, and Draper's scarf flown as the flag."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props import *
from office import world
def floor(c, c2, kind="tile", n=9, r=11.0):
    q = random.Random(4); cyl(r+.3, .2, (0, -.115, 0), mat(c2), 56)
    if kind == "tile":
        s = 2*r/n/1.0
        for i in range(n):
            for j in range(n):
                x, z = -r+s*(i+.5), -r+s*(j+.5)
                if math.hypot(x, z) < r-.4: box((s-.05, .05, s-.05), (x, -.025, z), mat(c if q.random() < .7 else c2, grain=1.3), bev=.015)
    elif kind == "stone":
        for k in range(130):
            a, d = q.uniform(0, 6.28), r*math.sqrt(q.random())*.97; w = q.uniform(.5, 1.1); m = 7; prism([(math.cos(2*math.pi*j/m)*w*q.uniform(.75, 1), math.sin(2*math.pi*j/m)*w*q.uniform(.75, 1)) for j in range(m)], .06, (math.cos(a)*d, -.02+q.uniform(-.015, .01), math.sin(a)*d), mat(c if k % 3 else c2, grain=1.5), (-90, 0, 0), .01)
def camp(dark=False):
    """Behind the crew, screen left."""
    with at((-3.35, 0, -1.95), (0, 24, 0)):
        tube([(-1.05, 0, -.3), (-.95, 2.75, -.35)], .028, wood(OAK), 6); scarf_cloth([(-.95, 2.66, -.33), (-.5, 2.55, -.3), (-.08, 2.68, -.26), (.36, 2.52, -.24), (.74, 2.62, -.2)], .24)          # Draper: the flag
        box((.78, .46, .52), (-.15, .23, -.1), mat("#b08a5a")); box((.8, .07, .54), (-.15, .44, -.1), mat("#96703f"))                              # Vig: a crate, his clock, the button he brought along
        with at((-.32, .47, -.14), k=.95): box((.34, .4, .16), (0, .2, 0), wood(WAL, True), bev=.02); quad(.29, .29, (0, .21, .084), img("clock", .25)); prism([(-.2, 0), (.2, 0), (0, .13)], .18, (0, .4, 0), wood(WAL)); ball(.022, (0, .55, 0), brass(), seg=8, rings=5)
        with at((.06, .47, -.06), k=.72): vig_button()
        with at((.78, 0, .12), (0, 0, 9)): stamp(.62)                                                                                            # Blitzo: the travel size
        with at((.62, 0, .62)): tape(.13)
        with at((-.98, 0, .5), (0, -20, 0), .8): dish()                                                                                          # Torque: listening
        for k, (x, z) in enumerate(((1.55, .5), (2.15, .15), (1.9, 1.05))):
            with at((x, 0, z), (0, -20-k*20, 0)): prism([(-.13, 0), (.13, 0), (0, .26)], .02, (0, 0, -.03), mat("#c9992e")); quad(.17, .17, (0, .09, 0), img(f"ev{k+1}"), (-14, 0, 0), .004)
        with at((-.1, 0, .72)): box((.52, .2, .26), (0, .1, 0), mat("#c9502e", "metal"), bev=.02); box((.54, .05, .28), (0, .21, 0), mat("#a5402a", "metal")); tube([(-.14, .23, 0), (-.12, .31, 0), (.12, .31, 0), (.14, .23, 0)], .013, char(), 5); mug((.36, 0, .05)); mug((.46, 0, -.03), "#3f5a66", 80); mug((.41, .097, .01), "#b85c34", 150)      # Claude: the toolbox, three coffees and the repaired lamp
        with at((-.55, 0, .82)): patched_lamp()
    lamp((-3.3, 1.25, -.9), "#ffcf8a", 20, .1); lamp((-2.8, 2.8, .1), "#ffd9a8", 26, .3)
def base_light(c, w=70, amb="#ffe2c0"): area((0, 7, 2.5), (0, 0, -1), (9, 6), amb, w*1.5); area((0, 6, -4), (0, 0, -3), (12, 4), c, w)
# ---------------------------------------------------------------- 1. a CI farm where every light is green and nothing has run
def pipeline():
    reset(); floor("#2b3b33", "#1f2b26"); camp(); q = random.Random(1); gl = "#3fd97f"
    for k, a in enumerate((-52, -31, -10.5, 10.5, 31, 52)):
        r = 8.6; x, z = math.sin(math.radians(a))*r, -math.cos(math.radians(a))*r+.8; h = 4.4+(k % 3)*.7
        with at((x, 0, z), (0, -a, 0)):
            box((2.7, h, .5), (0, h/2, 0), mat("#26302c", "metal"), bev=.04); box((2.9, .22, .7), (0, .11, 0), char()); box((2.8, .14, .6), (0, h, 0), char()); n = int((h-.8)/.52)
            for i in range(5):
                for j in range(n):
                    p = (-1.0+i*.5, .75+j*.52, .26); lie = (k, i, j) == (3, 1, 3)
                    cyl(.165, .05, p, char(), 14, rot=(90, 0, 0)); cyl(.125, .05, (p[0], p[1], p[2]+.03), mat("#e2452f" if lie else gl, glow=2.6 if lie else q.uniform(.7, 1.15)), 12, rot=(90, 0, 0))
                    if not lie and q.random() < .16: box((.035, q.uniform(.12, .3), .012), (p[0]+q.uniform(-.06, .06), p[1]-.2, p[2]+.02), mat(gl, glow=.6), bev=0)         # the paint ran
            if k in (1, 4): quad(1.0, .38, (.3, 1.3 if k == 1 else 2.1, .34), img("wet_paint"), (0, 0, -6 if k == 1 else 5), .006)
    with at((1.05, 0, -5.4)):       # still wet
        lathe([(.17, 0), (.2, .32), (.215, .33), (.19, .33), (.17, .28), (0, .28)], (0, 0, 0), mat("#8d9096", "metal"), 14); cyl(.175, .01, (0, .285, 0), mat(gl, glow=.6), 14); box((.05, .4, .02), (.12, .42, 0), wood(OAK), (0, 0, -24)); splat(.3, (.45, .012, .3), mat(gl, glow=.35), (-90, 0, 0), 4)
        with at((-.9, 0, -.5)): [box((.05, 2.6, .05), (s*.25, 1.3, 0), wood(OAK), (-9, 0, 0)) for s in (-1, 1)]; [box((.48, .04, .06), (0, .35+j*.34, .04+-.054*(j*1.0+1)+.1), wood(OAK)) for j in range(7)]
    with at((0, 0, -3.95)):         # approvals, on a belt, stamped before they arrive
        box((9.5, .14, .95), (1.6, .72, 0), mat("#1d2321"), bev=.03); [cyl(.06, .98, (-3+j*.62, .66, 0), mat("#8d9096", "metal"), 8, rot=(90, 0, 0)) for j in range(15)]; [box((.1, .66, .8), (x, .33, 0), char()) for x in (-2.6, .2, 3.0, 5.8)]
        for j in range(9): quad(.5, .63, (-2.6+j*1.02, .8, .02), img("approved"), (-90, q.uniform(-9, 9), 0), .012)
        with at((2.5, 0, 0)): [box((.16, 2.7, .2), (s*.66, 1.35, -.0), char()) for s in (-1, 1)]; box((1.6, .3, .5), (0, 2.75, 0), mat("#2f7a4c")); cyl(.07, .8, (0, 2.3, 0), mat("#b7bcc2", "metal"), 10); cyl(.36, .28, (0, 1.8, 0), mat("#2f7a4c"), 20, bev=.03); box((.85, .16, .03), (0, 2.75, .26), mat(gl, glow=1.4))
    for k, x in enumerate((-1.7, -1.35, -1.0)): tube([(x, .03, -5.3), (x+.1, .03, -3.0), (x+.35+k*.1, .03, -2.2)], .03, mat(["#d9b33c", "#c22f26", "#4f8a86"][k]), 6); tube([(x+.65+k*.1, .03, -1.75), (x+1.3+k*.2, .03, -1.0), (x+3.0+k*.3, .03, -.55)], .03, mat(["#d9b33c", "#c22f26", "#4f8a86"][k]), 6)      # lint, guard, budget: cut
    base_light("#9fe8bd", 90); [area((x, 3, -6.2), (x*.6, 0, -1), (3, 3), gl, 26) for x in (-4.5, 0, 4.5)]; world("#1c3a2a", .5)
# ---------------------------------------------------------------- 2. a library quoting itself in a circle
def archive():
    reset(); floor("#4a3a52", "#372b40"); camp(); q = random.Random(2)
    for k, a in enumerate((-58, -39, -20, 0, 20, 39, 58)):
        r = 8.4; x, z = math.sin(math.radians(a))*r, -math.cos(math.radians(a))*r+1.0
        with at((x, 0, z), (0, -a, 0), (2.35, 2.35+(k % 2)*.35, 2.0)): bookshelf(1.12, 2.1, 20+k)
    with at((0, 0, -4.7)):          # the ink the heads come out of
        lathe([(1.5, 0), (1.62, .1), (1.6, .42), (1.42, .46), (1.36, .3)], (0, 0, 0), mat("#6b5a78"), 30); cyl(1.38, .02, (0, .33, 0), mat("#1c1430"), 30); splat(.42, (.4, .345, .3), mat("#30205a"), (-90, 0, 0), 3); splat(.5, (2.0, .012, .7), mat("#1c1430"), (-90, 0, 0), 5)
    for k in range(12):             # every book cites the next one
        a = 2*math.pi*k/12; R = 2.35; p = (math.cos(a)*R, 4.05+math.sin(a*2)*.12, -4.7+math.sin(a)*R*.72)
        with at(p, (0, -math.degrees(a)+90, 18), 1.55):
            for s in (-1, 1): box((.2, .03, .28), (s*.1, .02, 0), mat(BK[k % 7]), (0, 0, s*16), .004); box((.18, .035, .25), (s*.095, .045, 0), mat("#efe6cc"), (0, 0, s*16), .004)
    torus(2.35, .018, (0, 4.0, -4.7), mat("#c58cff", glow=2.2), seg=44, sides=5); torus(2.05, .01, (0, 4.0, -4.7), mat("#c58cff", glow=1.6), seg=44, sides=4)
    with at((2.5, 0, -3.5), (0, -16, 0)): lathe([(.34, 0), (.3, .06), (.07, .14), (.06, 1.0), (.1, 1.06)], (0, 0, 0), wood(WAL, True), 12); box((.72, .05, .56), (0, 1.14, .02), wood(WAL), (28, 0, 0)); quad(.44, .56, (0, 1.18, .03), img("source_me"), (-62, 0, 0), .03)
    with at((-1.95, 0, -3.3), (0, 10, 0)): cyl(.05, 2.5, (0, 1.25, 0), wood(DARK), 8); ball(.075, (0, 2.53, 0), brass(), seg=8, rings=6); quad(1.15, .41, (.24, 2.2, .06), img("arrow_r"), (0, 0, 3), .04); quad(1.15, .41, (-.24, 1.72, .06), img("arrow_l"), (0, 0, -4), .04)
    for k, (x, z, n) in enumerate(((3.7, -3.0, 9), (4.4, -3.6, 14), (-3.1, -4.4, 11), (5.0, -1.8, 5))):
        for j in range(n): book((x+q.uniform(-.05, .05), j*.075, z+q.uniform(-.05, .05)), BK[(j+k) % 7], .5, .075, .36, q.uniform(-20, 20))
    for k in range(9): quad(.32, .41, (q.uniform(-2, 5.5), .015, q.uniform(-3.4, .4)), img("source_me"), (-90, q.uniform(0, 360), 0), .004)
    for x in (-2.9, 2.9): lathe([(.24, 0), (.2, .05), (.035, .12), (.035, 1.5), (.14, 1.6)], (x, 0, -5.5), brass(), 12); ball(.17, (x, 1.78, -5.5), mat("#ffdfa6", glow=5), seg=14, rings=9); lamp((x, 1.85, -5.0), "#ffcf90", 42)
    base_light("#cbb2ff", 110); area((0, 4.2, -4.6), (0, 0, -4), (4, 4), "#c58cff", 40); lamp((2.5, 2.4, -2.6), "#ffe0b0", 22); world("#3a2c52", .5)
# ---------------------------------------------------------------- 3. every number goes up
def dashboard():
    reset(); floor("#433c38", "#332e2c"); camp(); g = mat("#e0a63a", "metal"); q = random.Random(3)
    for k in range(11):
        x = -6.6+k*1.32; h = .8+k*.18+(k/10)**2*4.4; z = -6.9+abs(k-5)*.13; box((1.0, h, 1.0), (x, h/2, z), mat(["#e0a63a", "#c98a2c"][k % 2], "metal"), bev=.035); box((1.06, .12, 1.06), (x, h+.03, z), mat("#ffd98a", glow=.55)); box((.72, .05, .02), (x, h-.3, z+.51), mat("#fff0c0", glow=1.4), bev=0)
    P = [(-6.4, 1.7, -6.0), (-4.2, 2.6, -6.0), (-2.6, 2.3, -6.0), (-.4, 3.6, -6.0), (1.2, 3.4, -6.0), (3.6, 5.2, -6.0), (5.6, 7.0, -6.0)]; tube(P, .1, mat("#fff0c0", glow=1.7), 8); [ball(.19, p, mat("#ffd25a", glow=1.2), seg=12, rings=8) for p in P[:-1]]
    with at(P[-1], (0, 0, -48)): prism([(-.45, -.1), (.45, -.1), (0, .62)], .22, (0, 0, 0), mat("#fff0c0", glow=1.7))
    for x, y, z, r, w in ((-3.7, 2.7, -4.9, 14, 2.1), (3.9, 2.5, -4.7, -18, 2.1)):
        with at((x, y, z), (0, r, 0)): box((w+.16, w*.656+.16, .12), (0, 0, 0), char(), bev=.02); quad(w, w*.656, (0, 0, .065), img("up", 1.15)); box((.12, y-.6, .12), (0, -(w*.33+(y-.7)/2), -.06), char()); box((.9, .06, .6), (0, -y+.03, 0), char())
    def loot(k, op=0):
        box((.9, .52, .7), (0, .26, 0), mat("#7c3f8a"), bev=.03); [box((.1, .56, .74), (x, .27, 0), g) for x in (-.32, .32)]; box((.22, .22, .06), (0, .42, .36), g)
        with at((0, .52, -.33), (-op, 0, 0)): prism([(math.cos(math.pi*j/8)*.35, math.sin(math.pi*j/8)*.24) for j in range(9)], .9, (0, 0, .33), mat("#8d4c9c"), (0, 90, 0), .01); [prism([(math.cos(math.pi*j/8)*.37, math.sin(math.pi*j/8)*.27) for j in range(9)], .1, (x, 0, .33), g, (0, 90, 0)) for x in (-.32, .32)]
    with at((1.75, 0, -4.7), (0, -8, 0), 1.7): loot(1, 62)        # a loot box for opening the next loot box
    with at((1.75, .8, -4.62), (0, 14, 6), .95): loot(1, 58)
    with at((1.77, 1.28, -4.55), (0, -20, -5), .5): loot(1, 0)
    for k in range(46):
        a, d = q.uniform(0, 6.28), q.uniform(.5, 1.7)**1.2; cyl(.09, .022, (1.75+math.cos(a)*d*1.3, .014+(.022 if k % 4 == 0 else 0), -4.0+math.sin(a)*d*.6), g, 10)
    for k, (x, z, n) in enumerate(((3.4, -3.6, 12), (3.65, -3.4, 7), (-2.1, -4.5, 15), (-1.85, -4.3, 9))): [cyl(.1, .026, (x+q.uniform(-.012, .012), .014+j*.028, z), g, 10) for j in range(n)]
    with at((-.55, 0, -3.5), (0, 8, 0)): box((.75, .5, .06), (0, .62, 0), char(), bev=.012); quad(.68, .42, (0, .62, .034), img("fun", .8)); tube([(0, .4, -.03), (0, .02, .0)], .02, char(), 5); cyl(.17, .025, (0, .014, 0), char(), 12); splat(.13, (.62, .012, .3), mat(RED), (-90, 0, 0), 8)      # the only graph Draper stopped at
    base_light("#ffd98a", 120); area((0, 3.5, -5), (0, 1, -1), (9, 3), "#ffc542", 46); lamp((-.5, 1.6, -2.6), "#e6e0ff", 14); world("#4a3614", .5)
# ---------------------------------------------------------------- 4. a cave of commits, glowing like coral
def rock(r, p, m, seed, k=(1, 1, 1), sub=2):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r); from mathutils import noise
    for v in bm.verts: n = noise.noise(v.co*1.1/r+Vector((seed*7.3, seed*3.1, seed))); v.co *= 1+n*.55; v.co = Vector((v.co.x*k[0], v.co.y*k[1], v.co.z*k[2]))
    emit(bm, m, xf(p))
def coral(p, h, c, seed, dead=.3, rot=0):
    q = random.Random(seed); live = mat(c, glow=1.5); node = mat(c, glow=3.0); off = mat("#5a4450")
    with at(p, (0, rot, 0)):
        def grow(a, d, L, r, lv):
            b = tuple(a[i]+d[i]*L for i in range(3)); gone = q.random() < dead and lv; m = off if gone else live; mid = tuple((a[i]+b[i])/2+q.uniform(-.05, .05)*L for i in range(3)); tube([a, mid, b], [r, r*.8, r*.62], m, 6); ball(r*1.75, b, off if gone else node, seg=9, rings=6)
            if lv < 3:
                for s in ((-1, 1) if lv < 2 else (q.choice((-1, 1)),)):
                    v = Vector((d[0]+s*q.uniform(.45, .85), d[1]*q.uniform(.7, 1.0), d[2]+q.uniform(-.3, .3))).normalized(); grow(b, tuple(v), L*q.uniform(.62, .82), r*.68, lv+1)
        grow((0, 0, 0), (0, 1, 0), h*.36, h*.028, 0)
def history():
    reset(); floor("#4b3a44", "#382a34", "stone"); camp(); q = random.Random(4); R = [mat(c, grain=1.8) for c in ("#5a4450", "#4a3843", "#664c58")]
    for k in range(17):
        a = math.radians(-82+k*10.3); r = q.uniform(8.0, 9.4); rock(q.uniform(1.4, 2.2), (math.sin(a)*r, q.uniform(.2, 1.0), -math.cos(a)*r+.8), R[k % 3], k, (1.05, q.uniform(1.4, 2.7), .9))
    for k in range(16):
        a = math.radians(-76+k*10); r = q.uniform(5.8, 9.2); L = q.uniform(1.4, 3.2); cyl(q.uniform(.3, .6), L, (math.sin(a)*r, 7.0-L/2, -math.cos(a)*r+.8), R[(k+1) % 3], 7, .03, rot=(180, 0, 0))
    for k, (x, z, h) in enumerate(((-2.4, -5.2, 2.8), (0.3, -6.2, 3.6), (2.5, -5.0, 2.5), (4.7, -4.6, 3.1), (-5.4, -4.6, 2.9), (6.1, -2.2, 2.2), (1.4, -4.2, 1.1), (-.9, -4.4, 1.2))): coral((x, 0, z), h, ["#ff6a86", "#5fd6c8", "#ffb06a"][k % 3], 30+k, .22 if k % 2 else .42, q.uniform(0, 90))
    with at((3.3, 0, -3.0), (0, -20, 0)):      # thirty years of a studio, squashed into one tidy line
        box((1.7, .2, .9), (0, .1, 0), char(), bev=.02); box((1.7, .24, .9), (0, 1.55, 0), mat("#7a3a8a", "metal"), bev=.03); [cyl(.06, 1.4, (s*.75, .8, 0), mat("#b7bcc2", "metal"), 8) for s in (-1, 1)]; cyl(.1, .55, (0, 1.2, 0), mat("#b7bcc2", "metal"), 10); box((1.35, .14, .75), (0, .9, 0), char())
        for j in range(22): box((1.1+q.uniform(-.1, .1), .026, .6), (q.uniform(-.03, .03), .215+j*.028, 0), mat(q.choice(["#e6dabd", "#cbb994", "#ff6a86", "#5fd6c8"])), (0, q.uniform(-4, 4), 0), 0)
    with at((-1.75, 0, -3.35), (0, 14, 0)): rock(.42, (0, .2, 0), R[0], 77, (1.3, .8, .9)); quad(1.15, .44, (0, .72, .1), img("commit"), (-12, 0, 2), .02); lamp((.3, 1.7, .9), "#ffdba6", 16)        # one of Duff's, still lit
    for k in range(14): a, d = q.uniform(-1.6, 1.6), q.uniform(3.4, 7); rock(q.uniform(.1, .28), (math.sin(a)*d, .06, -math.cos(a)*d), R[k % 3], 50+k, sub=1)
    base_light("#ffb8c6", 88); [lamp((x, 1.6, z), c, 30, .3) for x, z, c in ((-2.4, -4.4, "#ff6a86"), (.3, -5.2, "#5fd6c8"), (4.7, -3.8, "#5fd6c8"), (2.4, -4.2, "#ffb06a"))]; world("#3c2230", .5)
# ---------------------------------------------------------------- 5. a factory with nobody at the controls, and one chair
def gear(r, n, p, m, rot=0, d=.22):
    pts = []
    for k in range(n*4): a = 2*math.pi*(k+.5)/(n*4); rr = r if (k % 4) < 2 else r*.84; pts.append((math.cos(a)*rr, math.sin(a)*rr))
    prism(pts, d, p, m, (0, 0, rot), .015); cyl(r*.32, d+.1, p, mat("#2a333d", "metal"), 16, rot=(90, 0, 0), bev=.02); [cyl(r*.11, d+.03, (p[0]+math.cos(k*1.2566)*r*.58, p[1]+math.sin(k*1.2566)*r*.58, p[2]), mat("#1c242c"), 10, rot=(90, 0, 0)) for k in range(5)]
def arm(p, rot, bend, c="#dfe4ea"):
    m = mat(c, "metal"); j = mat("#2a333d", "metal"); y = mat("#3fc6e6", glow=2.0)
    with at(p, (0, rot, 0)):
        cyl(.42, .22, (0, .11, 0), j, 18, bev=.02); cyl(.3, .5, (0, .45, 0), m, 16, .24); ball(.27, (0, .8, 0), j, seg=14, rings=9); torus(.31, .02, (0, .3, 0), y, seg=18, sides=4)
        with at((0, .8, 0), (0, 0, bend)):
            box((.24, 1.5, .26), (0, .78, 0), m, bev=.04); ball(.22, (0, 1.6, 0), j, seg=14, rings=9)
            with at((0, 1.6, 0), (0, 0, -bend-78)): box((.18, 1.2, .2), (0, .62, 0), m, bev=.035); ball(.13, (0, 1.26, 0), j, seg=10, rings=7); [box((.05, .3, .1), (s*.1, 1.45, 0), j, (0, 0, s*-9)) for s in (-1, 1)]; torus(.125, .014, (0, 1.05, 0), y, seg=14, sides=4)
def foundry():
    reset(); floor("#3a4754", "#2c3742"); camp(); q = random.Random(5); W = mat("#46535f", "metal"); cy = mat("#3fc6e6", glow=2.4)
    for k, a in enumerate((-60, -40, -20, 0, 20, 40, 60)):
        r = 8.9; x, z = math.sin(math.radians(a))*r, -math.cos(math.radians(a))*r+1.0
        with at((x, 0, z), (0, -a, 0)): box((3.1, 5.6, .4), (0, 2.8, 0), W, bev=.04); [box((2.6, .05, .04), (0, y, .22), mat("#2a333d")) for y in (1.2, 2.6, 4.0)]; box((.14, 5.6, .6), (1.55, 2.8, .05), mat("#2a333d", "metal"), bev=.02); box((2.0, .05, .03), (0, 4.9, .23), cy, bev=0)
    with at((0, 0, -7.5)):          # the furnace Fable walks out of
        prism([(-1.7, 0), (-1.15, 0), (-1.15, 1.5)]+[(-math.cos(math.pi*k/10)*1.15, 1.5+math.sin(math.pi*k/10)*1.15) for k in range(1, 10)]+[(1.15, 1.5), (1.15, 0), (1.7, 0), (1.7, 3.3), (-1.7, 3.3)], .7, (0, 0, .1), mat("#59656f", "metal")) if False else None
        for s in (-1, 1): box((.6, 2.1, .8), (s*1.5, 1.05, 0), mat("#59656f", "metal"), bev=.04)
        tube([(-1.5, 2.0, .05)]+[(-math.cos(math.pi*k/10)*1.45, 2.0+math.sin(math.pi*k/10)*1.1, .05) for k in range(11)]+[(1.5, 2.0, .05)], .34, mat("#59656f", "metal"), 8); quad(2.6, 2.6, (0, 1.35, -.02), mat("#ff9a4a", glow=2.6)); cyl(1.2, .02, (0, 2.0, -.03), mat("#ff9a4a", glow=2.6), 24, rot=(90, 0, 0)); cyl(.75, .02, (0, 1.6, 0), mat("#ffe0a6", glow=4), 24, rot=(90, 0, 0)); [box((.09, 2.4, .09), (x, 1.2, .12), mat("#1c242c")) for x in (-.8, -.27, .27, .8)]
    for r, n, p, a in ((1.15, 14, (-3.6, 3.6, -6.4), 0), (.75, 10, (-2.1, 4.65, -6.5), 11), (.95, 12, (3.3, 4.0, -6.5), 5), (.6, 9, (4.65, 3.1, -6.1), 0)): gear(r, n, p, mat("#7a8794", "metal"), a)
    with at((1.2, 0, -4.1)):        # the perfect game, over and over
        box((8.6, .16, .95), (0, .74, 0), mat("#1d242b"), bev=.03); [cyl(.06, .98, (-4+j*.62, .68, 0), mat("#8d9096", "metal"), 8, rot=(90, 0, 0)) for j in range(14)]; [box((.1, .66, .8), (x, .33, 0), mat("#2a333d", "metal")) for x in (-3.8, -1.2, 1.2, 3.8)]; box((8.6, .04, .02), (0, .74, .49), cy, bev=0)
        for j in range(8): box((.5, .62, .16), (-3.6+j*1.04, 1.14, .05), mat("#eef1f4"), (0, 0, 0), .015); box((.36, .1, .01), (-3.6+j*1.04, 1.28, .135), mat("#3fc6e6"), bev=0)
    arm((-1.0, 0, -5.5), 20, -24); arm((1.9, 0, -5.4), 0, 20); arm((4.6, 0, -5.0), -20, -22)
    torus(3.1, .12, (0, 5.5, -4.6), mat("#cdd6de", "metal"), (14, 0, 0), 48, 8, .93); torus(3.1, .045, (0, 5.36, -4.6), cy, (14, 0, 0), 48, 5, .93)       # not quite closed
    with at((-2.55, 0, -4.4), (0, 12, 0)): cyl(.04, 1.7, (0, .85, 0), mat("#8d9096", "metal"), 8); quad(1.1, .42, (0, 1.75, .04), img("no_chairs"), thick=.03)
    with at((-2.2, 0, -2.7), (0, 34, 0)):
        m = wood("#a8683a"); box((.44, .05, .42), (0, .46, 0), m); [box((.05, .46, .05), (x*.18, .23, z*.17), m) for x in (-1, 1) for z in (-1, 1)]; [box((.05, .5, .05), (x*.18, .72, -.17), m) for x in (-1, 1)]; [box((.36, .08, .03), (0, .66+k*.13, -.17), m) for k in range(3)]; box((.4, .05, .38), (0, .5, 0), mat("#b8323a", "cloth"), bev=.02)
        lamp((0, 3.4, .4), "#ffd9a0", 60, .08, 34, (0, .3, 0))
    base_light("#a9dcf0", 105); area((0, 1.8, -6.6), (0, .6, -2), (2.4, 2.2), "#ff9a4a", 60); area((0, 5.0, -4.4), (0, 0, -3), (5, 5), "#7fe0f4", 42); world("#1e3444", .5)
PLACES = {"pipeline": pipeline, "archive": archive, "dashboard": dashboard, "history": history, "foundry": foundry}
