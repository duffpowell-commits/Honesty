"""The studio's furniture, one function per piece. Origin: on the floor, back edge at z=0 unless noted, front toward +z."""
from setlib import *
OAK, WAL, DARK, BRASS, CHAR, PAPER = "#a87445", "#63402a", "#3a2a22", "#c0913f", "#34373d", "#e6dabd"
RED, SCARF1, SCARF2, COG = "#c22f26", "#b8323a", "#e2a945", "#9c5230"
def wood(c=OAK, v=False): return mat(c, "woodv" if v else "wood")
def brass(): return mat(BRASS, "metal")
def char(): return mat(CHAR, "metal")
def legs(w, d, h, m, t=.07, inset=.06):
    for x in (-1, 1):
        for z in (inset+t/2, d-inset-t/2): box((t, h, t), (x*(w/2-inset-t/2), h/2, z), m)
def stack_paper(p, n, w=.21, d=.29, neat=True, seed=0, rot=0):
    q = random.Random(seed)
    for k in range(n): box((w, .03, d), (p[0]+(0 if neat else q.uniform(-.03, .03)), p[1]+.016+k*.031, p[2]+(0 if neat else q.uniform(-.03, .03))), mat(PAPER if k % 2 else "#d8caa6"), (0, rot if neat else q.uniform(-22, 22), 0), 0)
def mug(p, c="#d9cfb8", rot=0, k=1.0):
    with at(p, (0, rot, 0), k): lathe([(.036, 0), (.042, .01), (.042, .095), (.036, .095), (.034, .03), (0, .03)], (0, 0, 0), mat(c), 9); torus(.026, .007, (.056, .05, 0), mat(c), (90, 0, 0), 8, 4)
# ================================================================ VIG: unhurried, owns the deadline, "don't touch it"
def vig_desk(w=1.75):
    m = wood(WAL); box((w, .06, .82), (0, .77, .41), m, bev=.02); box((w-.3, .012, .56), (0, .806, .41), mat("#2f4037", "cloth"), bev=0); torus(1, .006, (0, 0, 0), brass()) if False else None
    for x in (-1, 1):
        X = x*(w/2-.27); box((.46, .7, .7), (X, .39, .41), m, bev=.015); box((.5, .07, .74), (X, .04, .41), wood(DARK))
        for k in range(3): box((.38, .19, .025), (X, .2+k*.215, .77), wood("#744d33")); box((.12, .02, .03), (X, .2+k*.215, .8), brass())
    box((w-.95, .5, .03), (0, .5, .1), wood(DARK))
def vig_button():
    """The release button, under a brass cage nobody is allowed to lift."""
    cyl(.17, .05, (0, .025, 0), wood(DARK), 16, bev=.01); cyl(.145, .03, (0, .06, 0), brass(), 16); lathe([(.095, 0), (.1, .05), (.075, .085), (0, .1)], (0, .07, 0), mat("#e23a24"), 16)
    for k in range(6):
        a = math.pi*k/6; tube([(math.cos(a)*math.cos(t)*.145, .075+math.sin(t)*.27, math.sin(a)*math.cos(t)*.145) for t in [math.pi*j/10 for j in range(11)]], .005, brass(), 4)
    torus(.145, .008, (0, .17, 0), brass(), seg=16, sides=4); ball(.02, (0, .36, 0), brass(), seg=8, rings=5); box((.35, .13, .015), (0, .065, .21), brass(), (-22, 0, 0)); quad(.33, .125, (0, .068, .221), img("dont_touch"), (-22, 0, 0))
def banker_lamp(glow=True):
    cyl(.085, .025, (0, .012, 0), brass(), 14); cyl(.012, .32, (0, .18, 0), brass(), 8)
    with at((0, .36, 0)): prism([(math.cos(math.pi*k/8)*.075, math.sin(math.pi*k/8)*.075) for k in range(9)], .32, (0, 0, 0), mat("#2f8a5a", glow=.55 if glow else 0), (0, 90, 0))
def wing_chair():
    m = mat(COG, "cloth"); d = mat("#7c3f24", "cloth")
    for x in (-1, 1):
        for z in (.1, .62): cyl(.03, .16, (x*.31, .08, z), wood(DARK), 6, .04)
        box((.15, .4, .68), (x*.36, .42, .4), m, bev=.035); box((.12, .55, .3), (x*.36, .86, .16), m, (0, 0, x*-3), .035); cyl(.085, .7, (x*.36, .62, .4), m, 10, rot=(90, 0, 0))
        for k in range(6): ball(.012, (x*.36, .3+k*.06, .745), brass(), seg=6, rings=4)
    box((.62, .16, .62), (0, .3, .42), d, bev=.03); box((.58, .15, .56), (0, .44, .44), m, bev=.035); box((.62, .86, .17), (0, .84, .12), m, (-7, 0, 0), .035)
    for r in range(3):
        for c in range(3): ball(.016, (-.17+c*.17, .72+r*.17, .205-r*.021), d, seg=6, rings=4)
def launch_clock(face=.34):
    """A longcase clock stopped five short of SHIP; the weight never stops swinging."""
    m = wood(WAL, True); d = wood(DARK, True)
    box((.62, .3, .4), (0, .15, .2), m, bev=.02); box((.68, .06, .46), (0, .33, .21), d); box((.46, 1.2, .06), (0, .96, .04), d)
    for x in (-1, 1): box((.07, 1.2, .3), (x*.22, .96, .18), m)
    box((.68, .06, .44), (0, 1.58, .21), d); box((.62, .66, .38), (0, 1.94, .2), m, bev=.02); quad(.52, .52, (0, 1.94, .4), img("clock", face)); torus(.262, .02, (0, 1.94, .4), brass(), (90, 0, 0), 22, 6)
    prism([(-.36, 0), (.36, 0), (.27, .14), (.1, .2), (0, .32), (-.1, .2), (-.27, .14)], .42, (0, 2.27, .21), m, bev=.012); ball(.045, (0, 2.62, .21), brass(), seg=8, rings=6)
def pendulum():      # origin: its pivot
    cyl(.009, .8, (0, -.4, 0), brass(), 6); cyl(.115, .03, (0, -.84, 0), brass(), 18, rot=(90, 0, 0), bev=.008); prism([(-.02, 0), (0, -.1), (.02, 0), (0, .1)], .012, (0, -.84, .02), mat("#b5281f"), (0, 0, 30))
def schedule(w=2.3):
    h = w*.3; box((w+.12, h+.12, .05), (0, 0, .025), wood(WAL)); quad(w, h, (0, 0, .052), img("schedule"))
    for x in (-.6, .6): tube([(x, h/2+.06, .03), (x, h/2+.2, .08), (x, h/2+.2, .22)], .01, brass(), 5); cyl(.035, .3, (x, h/2+.18, .23), brass(), 8, rot=(0, 0, 90))
def compass_inlay(r=.52):
    cyl(r, .008, (0, .004, 0), wood(DARK), 24); cyl(r*.9, .01, (0, .005, 0), wood("#8a5c36"), 24)
    for k in range(8):
        a = math.pi*k/4; L = r*(.84 if k % 2 == 0 else .5); w = r*.13
        flat([(math.cos(a)*L, math.sin(a)*L), (math.cos(a+math.pi/2)*w, math.sin(a+math.pi/2)*w), (math.cos(a-math.pi/2)*w, math.sin(a-math.pi/2)*w)], (0, .012+k*.0005, 0), brass() if k else mat(RED), (-90, 0, 0))
# ================================================================ BLITZO: can't stand still, biggest stamp in the building, tape to match
def stamp(k=1.0, face=False):
    """Stands on its face. The big one is taller than he is."""
    with at((0, 0, 0), k=k):
        cyl(.5, .07, (0, .035, 0), mat("#7c1d18"), 22); cyl(.52, .2, (0, .17, 0), mat(RED), 22, bev=.03); lathe([(.3, .27), (.16, .4), (.13, .62), (.2, .8), (.13, .92)], (0, 0, 0), wood("#7a4a2c", True), 14); ball(.27, (0, 1.12, 0), mat(RED), (1, .92, 1), seg=16, rings=10); torus(.15, .03, (0, .93, 0), brass(), seg=16)
        if face: quad(.9, .9, (0, -.002, 0), img("stampface"), (90, 0, 0))
def ink_pad(): box((1.35, .1, 1.2), (0, .05, 0), char(), bev=.02); box((1.2, .03, 1.05), (0, .105, 0), mat("#8a1712"), bev=0); [splat(.13, (x, .012, z), mat("#8a1712"), (-90, 0, 0), s, 4) for x, z, s in ((.85, .3, 1), (-.8, .55, 2), (.2, .8, 3))]
def tape(R=.12, c="#8d9096", h=.07):
    lathe([(R*.62, 0), (R, 0), (R, h), (R*.62, h)], (0, 0, 0), mat(c), 14); lathe([(R*.56, .004), (R*.63, .004), (R*.63, h-.004), (R*.56, h-.004)], (0, 0, 0), mat("#b98d5c"), 14)
def tape_tower():
    y = 0
    for k, (R, c) in enumerate(((.2, "#8d9096"), (.17, "#c9bfa4"), (.19, "#8d9096"), (.15, RED), (.17, "#8d9096"), (.13, "#d9b33c"))):
        with at(((k % 2-.5)*.035, y, (k % 3-1)*.02)): tape(R, c, .085)
        y += .086
def bug_bag():        # origin: the hook it hangs from; a heavy bag sewn as a bug, taped twice
    for k in range(5): torus(.03, .008, (0, -.04-k*.055, 0), char(), (90, 90*(k % 2), 0), 8, 4)
    b = mat("#4a5a3a", "cloth"); s = mat("#39482d", "cloth")
    ball(.29, (0, -1.0, 0), b, (1, 1.5, .85), seg=16, rings=12); ball(.2, (0, -.5, .02), s, (1, .85, .95), seg=14, rings=8); torus(.262, .012, (0, -.8, 0), s, seg=18, sides=4); torus(.285, .012, (0, -1.12, 0), s, seg=18, sides=4)
    for x in (-1, 1):
        for y, l in ((-.78, .3), (-1.0, .34), (-1.2, .28)): tube([(x*.24, y, .02), (x*(.24+l*.6), y+.1, .06), (x*(.24+l), y-.12, .08)], .022, s, 5)
        tube([(x*.07, -.36, .05), (x*.13, -.2, .1), (x*.25, -.17, .14)], .012, s, 5)
        for a in (45, -45): box((.1, .022, .012), (x*.085, -.49, .2), mat("#efe6cc"), (0, x*18, a), 0)
    tube([(-.08, -.6, .195), (-.03, -.62, .205), (.03, -.6, .205), (.08, -.63, .19)], .008, mat("#efe6cc"), 4)
    for y, a in ((-.95, 12), (-1.18, -9)): lathe([(.297 if y > -1.1 else .28, -.045), (.299 if y > -1.1 else .275, .045)], (0, y, 0), mat("#a3a6aa"), 18, (0, 0, a))
def pinned(n, w=.3, rot=0, p=(0, 0, 0)): quad(w, w*1.27, p, img(n), (0, 0, rot), .008); ball(.014, (p[0], p[1]+w*.55, p[2]+.02), mat(RED), seg=6, rings=4)
def tipped_chair():
    m = wood("#7b4c2d")
    with at((0, .24, 0), (-96, 20, 4)):
        box((.42, .05, .42), (0, .46, 0), m); [box((.05, .46, .05), (x*.18, .23, z*.18), m) for x in (-1, 1) for z in (-1, 1)]; [box((.05, .5, .05), (x*.18, .72, -.18), m) for x in (-1, 1)]; [box((.36, .08, .03), (0, .66+k*.16, -.18), m) for k in (0, 1, 2)]
        [box((.075, .13, .075), (x*.18, y, z*.18), mat("#a3a6aa"), bev=0) for x, y, z in ((-1, .2, 1), (1, .3, 1), (1, .7, -1))]; box((.4, .1, .05), (0, .82, -.18), mat("#a3a6aa"), (0, 0, 9), 0)
def blitzo_desk(w=1.5):
    m = wood("#925d38"); box((w, .07, .74), (0, .78, .37), m, bev=.02); legs(w, .74, .75, m, .085); box((w-.2, .16, .04), (0, .66, .68), m); box((.5, .11, .02), (-.3, .66, .71), wood("#7b4c2d")); box((.12, .02, .03), (-.3, .66, .73), brass())
    q = random.Random(3)
    for k in range(16): quad(.21, .27, (q.uniform(-w*.42, w*.42), .817+k*.004, q.uniform(.14, .6)), img(f"stamped{k % 5}"), (-90, q.uniform(-60, 60), 0), .003)
    with at((.45, .88, .3)): stamp(.2)
    with at((-.5, .88, .22), (0, 0, 0)): tape(.09, "#a3a6aa", .06)
    splat(.1, (.1, .72, .745), mat("#8a1712"), seed=9)
def stamp_rack():      # on the wall, centred
    box((1.15, .07, .12), (0, .36, .06), wood(WAL))
    for x, k in ((-.33, .5), (.14, .36), (.43, .24)):
        with at((x, .32-.62*k*.9, .1), (-90, 0, 0), k):
            pass
        with at((x, .06, .06), k=k): cyl(.5, .14, (0, 0, .07), mat(RED), 20, rot=(90, 0, 0), bev=.02); quad(.74, .74, (0, 0, .145), img("stampface")); cyl(.04, .5, (0, .6, .05), brass(), 6)
def paw_trail(pts, m, k=.085):
    """pts: [(x,y,z, rx,ry,rz)] a paw per entry"""
    for p in pts: paw(p[:3], m, p[3:], k)
# ================================================================ TORQUE: reads the evidence before anyone stamps anything
def evidence_board(w=2.15, h=1.3):
    box((w+.12, h+.12, .05), (0, 0, .025), wood(OAK)); box((w, h, .02), (0, 0, .05), mat("#a9814f", "cloth"), bev=0)
    P = [("photo_tick", -.78, .3, .44, -5), ("receipt", -.02, .02, .5, 2), ("photo_green", .74, .32, .44, 4), ("photo_cab", -.74, -.3, .44, 5), ("note_who", .74, -.3, .4, -4)]; P = [(n, x*w/2.15, y*h/1.3, s*w/2.15, r) for n, x, y, s, r in P]
    for n, x, y, s, r in P: quad(s, s*(1.27 if n == "receipt" else .87), (x, y, .062), img(n), (0, 0, r), .008); ball(.02, (x, y+s*(.56 if n == "receipt" else .36), .085), mat(RED), seg=6, rings=4)
    pin = {n: (x, y+s*(.56 if n == "receipt" else .36), .09) for n, x, y, s, r in P}
    for a, b in (("photo_tick", "receipt"), ("receipt", "photo_green"), ("photo_cab", "receipt"), ("photo_cab", "note_who"), ("photo_green", "note_who")): tube(sag(pin[a], pin[b], .03, 5), .007, mat("#d2342a"), 4)
def inspect_bench(w=1.7):
    m = wood(OAK); box((w, .06, .76), (0, .8, .38), m, bev=.02); legs(w, .76, .78, m); box((w-.25, .04, .6), (0, .24, .38), wood("#8a5c36"))
    for k, x in enumerate((-.5, -.12, .28)): crate((x, .26, .38), .32, .24, .4)
    # a green light, in a vice, on trial
    box((.2, .1, .16), (0, .88, .4), char()); cyl(.045, .08, (0, .97, .4), brass(), 10); lathe([(.045, 0), (.085, .06), (.09, .11), (.06, .17), (0, .19)], (0, 1.0, .4), mat("#46d98a", glow=2.2), 12)
    for x in (-1, 1): box((.03, .12, .13), (x*.1, .98, .4), char())
    for x in (-.62, -.44): jar((x, .83, .24))
    stack_paper((.55, .83, .4), 4, neat=True, rot=8)
def magnifier(p0=(.62, 0, .12), head=(.1, .62, .36), R=.27):
    """The arm and the glass: bigger than his head, aimed at the light. Heights from the bench top."""
    b = brass(); cyl(.09, .04, (p0[0], .02, p0[2]), char(), 12); e1 = (p0[0]+.16, .48, p0[2]); e2 = (p0[0]-.05, .86, p0[2]+.05)
    for a, c in (((p0[0], .02, p0[2]), e1), (e1, e2)): tube([a, c], .02, b, 6)
    for e in (e1, e2): ball(.036, e, char(), seg=8, rings=6)
    with at(head, (18, 10, 0)): torus(R, .03, (0, 0, 0), b, (90, 0, 0), 26, 7); cyl(R*.94, .012, (0, 0, 0), mat("#bcd8dc", glow=.42), 26, rot=(90, 0, 0)); box((.1, .035, .012), (-.09, .11, .012), mat("#f2fbff", glow=.9), (0, 0, 40), 0)
    tube([e2, (head[0]+R*.9, head[1]+R*.55, head[2])], .018, b, 6)
def jar(p, k=1.0):
    with at(p, k=k): cyl(.065, .2, (0, .1, 0), mat("#b9cbb8"), 12, bev=.012); cyl(.068, .035, (0, .215, 0), wood("#7b4c2d"), 12); ball(.035, (0, .09, .042), mat("#3a2c22"), (1, .8, .8), seg=8, rings=5); [tube([(s*.02, .09+y, .06), (s*.055, .1+y*1.6, .05)], .005, mat("#3a2c22"), 4) for s in (-1, 1) for y in (-.02, .01, .035)]
def crate(p, w=.36, h=.28, d=.42, label="case", rot=0):
    with at(p, (0, rot, 0)): box((w, h, d), (0, h/2, 0), mat("#b79a6c")); box((w+.02, .07, d+.02), (0, h-.03, 0), mat("#a58858")); quad(w*.72, w*.3, (0, h*.42, d/2+.004), img(label), thick=.003)
def dish():           # he hears it before it prints
    cyl(.02, .95, (0, .62, 0), char(), 8)
    for k in range(3): a = 2*math.pi*k/3+.5; tube([(0, .55, 0), (math.cos(a)*.34, .02, math.sin(a)*.34)], .016, char(), 5)
    with at((0, 1.28, 0), (-14, 24, 0)):
        with at((0, 0, 0), (90, 0, 0)): lathe([(.03, -.12), (.2, -.08), (.36, .02), (.44, .13), (.43, .14), (.35, .045), (.19, -.05), (0, -.09)], (0, 0, 0), mat("#b9b3a2", "metal"), 22); torus(.437, .016, (0, .135, 0), mat("#4f8a86"), seg=22, sides=5)
        for k in range(3): a = 2*math.pi*k/3; tube([(math.cos(a)*.4, math.sin(a)*.4, .11), (0, 0, .34)], .008, char(), 4)
        ball(.045, (0, 0, .34), char(), seg=8, rings=6)
    with at((.0, .72, .06), (8, 0, 0)): torus(.12, .016, (0, 0, 0), char(), (90, 0, 0), 14, 5, .5); [cyl(.06, .05, (x*.12, -.03, 0), char(), 12, rot=(0, 0, 90)) for x in (-1, 1)]; [cyl(.062, .012, (x*.148, -.03, 0), brass(), 12, rot=(0, 0, 90)) for x in (-1, 1)]
def stool(h=.55, c="#4f8a86"): cyl(.17, .05, (0, h, 0), mat(c, "cloth"), 14, bev=.012); [tube([(math.cos(a)*.08, h-.02, math.sin(a)*.08), (math.cos(a)*.2, .01, math.sin(a)*.2)], .016, char(), 5) for a in (.8, 2.37, 3.94, 5.5)]; torus(.15, .01, (0, .2, 0), char(), seg=14, sides=4)
# ================================================================ CLAUDE: hour fourteen; every fix has a fix
def monitor(n, w=.62, glow=1.5, rot=(0, 0, 0), stand=True):
    h = w*.66
    with at((0, 0, 0), rot):
        if stand: box((.24, .02, .18), (0, .01, 0), char()); cyl(.022, .16, (0, .09, -.02), char(), 8)
        box((w+.05, h+.05, .05), (0, .16+h/2, 0), char(), bev=.012); quad(w, h, (0, .16+h/2, .027), img(n, glow)); box((w*.5, h*.5, .05), (0, .16+h/2, -.04), char())
def book(p, c, w=.24, h=.045, d=.17, rot=0): box((w, h, d), (p[0], p[1]+h/2, p[2]), mat(c), (0, rot, 0), .004); box((w*.96, h*.7, d*.98), (p[0], p[1]+h/2, p[2]+.006), mat(PAPER), (0, rot, 0), 0)
BK = ["#7c3f2c", "#3f5560", "#8a6a34", "#56663e", "#6a3a4a", "#9a5b34", "#40464e"]
def fix_bench(w=2.1):
    m = wood("#9a6a40"); box((w, .08, .8), (0, .8, .4), m, bev=.02)
    for x, z in ((-1, .1), (-1, .7), (1, .1)): box((.09, .78, .09), (x*(w/2-.1), .39, z), m)
    # the fourth leg gave up: books, a jack, and a clamp holding the clamp
    X = w/2-.12
    for k in range(6): book((X, k*.055, .68), BK[k % 7], .26, .055, .2, (-1)**k*7)
    prism([(-.13, 0), (0, -.09), (.13, 0), (0, .09)], .07, (X, .45, .68), mat("#c9502e", "metal"), bev=.008); cyl(.02, .5, (X, .55, .68), char(), 6); box((.16, .03, .12), (X, .74, .68), char())
    box((w-.5, .04, .55), (-.1, .16, .36), m)
    with at((-.45, .19, .36)): cyl(.13, .75, (0, .13, 0), mat("#4b5b6b", "cloth"), 12, rot=(0, 0, 90)); [torus(.135, .012, (x, .13, 0), mat("#a3a6aa"), (0, 0, 90), 14, 4) for x in (-.2, .2)]; box((.4, .1, .28), (.62, .06, 0), mat("#d8cdb4", "cloth"), bev=.03)     # the bed he won't use
def screens():        # stand on the bench top; back edge at z=0
    with at((-.62, 0, .24), (0, 22, 0)):
        for k in range(3): book((0, k*.05, 0), BK[k+2], .28, .05, .22, k*9)
        with at((0, .15, 0)): monitor("code1", .5, 1.3)
    with at((.06, 0, .2)): monitor("code0", .86, 1.35)
    with at((.74, 0, .26), (0, -24, 0)):
        with at((0, 0, 0), (0, 0, -7)): monitor("code2", .46, 1.3)
        box((.12, .05, .16), (.1, .0, 0), wood(DARK))
    box((.5, .025, .17), (.02, .013, .55), char()); [box((.44, .012, .024), (.02, .03, .49+k*.035), mat("#c9c2b2"), bev=0) for k in range(4)]; quad(.16, .16, (.33, .64, .235), img("note_works"), (0, 0, -6), .004)
def mug_pyramid(n=4):
    for r in range(n):
        for k in range(n-r): mug(((k-(n-r-1)/2)*.1, r*.097, (r % 2)*.012), ["#d9cfb8", "#b85c34", "#3f5a66", "#d9b33c"][(r*3+k) % 4], 40*k+r*70)
def pegboard(w=1.7, h=.8):
    box((w+.08, h+.08, .04), (0, 0, .02), wood(OAK)); box((w, h, .02), (0, 0, .04), mat("#8c7a5c"), bev=0); z = .07; s = char(); q = wood("#b06a38", True)
    box((.05, .4, .03), (-.68, -.06, z), q); box((.2, .08, .05), (-.68, .16, z), s)                                  # hammer
    box((.045, .42, .025), (-.42, -.03, z), s); torus(.06, .02, (-.42, .2, z), s, (90, 30, 0), 12, 5, .8); torus(.045, .018, (-.42, -.25, z), s, (90, 0, 0), 12, 5)     # spanner
    prism([(-.24, -.1), (.2, -.03), (.2, .06), (-.24, .06)], .012, (0, .1, z), mat("#b7bcc2", "metal")); torus(.07, .022, (.25, .1, z), q, (90, 0, 0), 10, 5)     # saw
    box((.42, .07, .03), (.0, -.2, z), mat("#d9b33c")); box((.1, .04, .034), (0, -.2, z), mat("#5fd08a", glow=.8), bev=0)     # level
    with at((.55, .12, z), (90, 0, 0)): tape(.1, "#a3a6aa", .05)
    with at((.72, -.12, z), (90, 0, 0)): tape(.08, "#c9502e", .05)
    flat([(-.03, -.2), (.03, -.2), (.03, .05), (.09, .05), (.09, .2), (-.09, .2), (-.09, .05), (-.03, .05)], (.5, -.18, .052), mat("#efe6cc"))     # the outline of the tool he is using
def patched_lamp():   # a lamp, clamped to a lamp, taped to a stick
    c = char(); cyl(.08, .03, (0, .015, 0), c, 12); tube([(0, .02, 0), (-.12, .34, 0)], .013, c, 6); box((.05, .11, .05), (-.115, .33, 0), mat("#a3a6aa"), (0, 0, 12), 0); tube([(-.1, .3, 0), (.05, .68, .02)], .013, brass(), 6); box((.06, .05, .06), (-.03, .47, .01), mat("#c9502e")); tube([(.05, .66, .02), (.24, .74, .08)], .013, c, 6)
    with at((.27, .7, .09), (24, 0, 32)): lathe([(.11, -.1), (.05, .04), (.03, .07), (0, .07)], (0, 0, 0), mat("#c9502e", "metal"), 12); ball(.045, (0, -.07, 0), mat("#ffe2a8", glow=9), seg=8, rings=6)
def duck(p, k=1.0, rot=0):
    with at(p, (0, rot, 0), k): y = mat("#ecc02e"); ball(.09, (0, .07, 0), y, (1, .75, 1.25), seg=12, rings=8); ball(.06, (0, .175, .06), y, seg=10, rings=7); box((.05, .018, .05), (0, .165, .125), mat("#d96a24"), bev=.005); [ball(.011, (s*.03, .195, .108), mat("#1c1620"), seg=6, rings=4) for s in (-1, 1)]; prism([(-.05, 0), (.05, 0), (0, .07)], .03, (0, .1, -.1), y, (-30, 0, 0))
def bin_of_tries():
    cyl(.17, .36, (0, .18, 0), char(), 14, .2, caps=False); cyl(.165, .02, (0, .02, 0), char(), 14); q = random.Random(5)
    for k in range(15):
        a, r = q.uniform(0, 6.28), (q.uniform(0, .13) if k < 9 else q.uniform(.24, .48)); y = .34+q.uniform(0, .1) if k < 9 else .045
        bm_ball(.05+q.uniform(0, .02), (math.cos(a)*r, y, math.sin(a)*r), k)
def bm_ball(r, p, seed):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r); q = random.Random(seed)
    for v in bm.verts: v.co *= q.uniform(.75, 1.12)
    emit(bm, mat(PAPER), xf(p))
def cables(a, b, n=5, seed=1, c=("#26282d", "#3d5a6b", "#a5482c", "#26282d", "#8a6a34")):
    q = random.Random(seed)
    for k in range(n): d = (k-n/2)*.035; tube(sag((a[0]+d, a[1], a[2]+q.uniform(-.02, .02)), (b[0]+d*1.4, b[1], b[2]), q.uniform(.02, .1), 9), .012, mat(c[k % len(c)]), 5)
# ================================================================ DRAPER: usually just a scarf passing the window
def scarf_cloth(pts, w=.17, th=.02, fringe=True):
    """A striped scarf laid along pts, flat side out (+z)."""
    P = [Vector(p) for p in pts]; out = []
    for a, b in zip(P, P[1:]): out += [a.lerp(b, k/3) for k in range(3)]
    out.append(P[-1])
    for k in range(len(out)-1):
        a, b = out[k], out[k+1]; t = (b-a).normalized(); s = Vector((0, 0, 1)).cross(t).normalized()*w/2
        bm = bmesh.new(); f = [bm.verts.new(q) for q in (a-s, b-s, b+s, a+s)]; g = [bm.verts.new(q+Vector((0, 0, th))) for q in (a-s, b-s, b+s, a+s)]
        bm.faces.new(f); bm.faces.new(g[::-1]); [bm.faces.new((f[i], g[i], g[(i+1) % 4], f[(i+1) % 4])) for i in range(4)]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces); emit(bm, mat(SCARF1 if (k//2) % 2 == 0 else SCARF2, "cloth"), Matrix.Identity(4))
    if fringe:
        a, b = out[-2], out[-1]; t = (b-a).normalized(); s = Vector((0, 0, 1)).cross(t).normalized()
        for k in range(5): p = b+s*(k-2)*w*.21; tube([p+Vector((0, 0, th/2)), p+t*.09+Vector((0, 0, th/2))], .008, mat(SCARF2, "cloth"), 4)
def dress_form():
    m = mat("#d9c7a2", "cloth"); [tube([(0, .32, 0), (math.cos(a)*.24, .02, math.sin(a)*.24)], .018, wood(DARK), 5) for a in (.5, 2.6, 4.7)]; cyl(.022, .6, (0, .6, 0), wood(DARK), 8)
    with at((0, .82, 0), k=(1.15, 1, .8)): lathe([(0, 0), (.15, .02), (.185, .1), (.135, .3), (.15, .38), (.2, .52), (.19, .62), (.1, .7), (.065, .72), (.06, .78), (0, .79)], (0, 0, 0), m, 16)
    ball(.04, (0, 1.64, 0), brass(), seg=8, rings=6)
    with at((0, 1.5, 0), (0, 0, 4)): torus(.115, .06, (0, 0, 0), mat(SCARF1, "cloth"), seg=16, sides=7); [torus(.115, .063, (0, 0, 0), mat(SCARF2, "cloth"), (0, a, 0), 4, 7, .06) for a in range(0, 360, 60)]
    scarf_cloth([(.07, 1.5, .13), (.1, 1.2, .2), (.06, .92, .2), (.12, .66, .17)], .16)
def drafting_table():
    m = wood(WAL); [box((.06, .74, .06), (x*.5, .37, z), m) for x in (-1, 1) for z in (.12, .5)]; box((1.0, .05, .05), (0, .16, .31), m)
    with at((0, .84, .34), (34, 0, 0)): box((1.3, .05, .86), (0, 0, 0), wood(OAK), bev=.012); quad(.96, .42, (0, .03, -.06), img("kern"), (-90, 0, 0), .004); box((1.2, .03, .05), (0, .04, .26), wood(DARK)); box((.46, .012, .035), (.05, .04, .2), brass()); quad(.24, .18, (-.5, .03, .3), img("swatches"), (-90, 8, 0), .004)
def bar_cart():       # one Old Fashioned, squared to the edge
    b = brass(); [cyl(.012, .8, (x*.3, .44, z*.18), b, 6) for x in (-1, 1) for z in (-1, 1)]; [ball(.035, (x*.3, .035, z*.18), char(), seg=8, rings=5) for x in (-1, 1) for z in (-1, 1)]; [box((.66, .025, .42), (0, y, 0), wood(WAL)) for y in (.26, .78)]; [tube([(-.3, .86, z), (.3, .86, z)], .01, b, 5) for z in (-.18, .18)]
    lathe([(.07, 0), (.08, .03), (.075, .14), (.025, .19), (.025, .25), (.035, .26)], (-.17, .79, 0), mat("#a5622a"), 8); ball(.03, (-.17, 1.08, 0), mat("#cfd8d8"), seg=8, rings=5); cyl(.045, .085, (.12, .835, .06), mat("#c9793a"), 10); box((.035, .035, .035), (.115, .88, .06), mat("#e9e2d2"), (0, 20, 0)); torus(.025, .006, (.15, .885, .06), mat("#d96a24"), (60, 0, 0), 8, 4)
    [cyl(.035, .24, (x, .4, 0), mat(c), 10, .02) for x, c in ((-.16, "#39482d"), (0, "#5a2a22"), (.14, "#39482d"))]
def mirror():         # step one: stop stamping the mirror
    with at((0, 0, .02), (-6, 0, 0)):
        prism([(-.38, 0), (.38, 0), (.38, 1.6), (.26, 1.82), (0, 1.92), (-.26, 1.82), (-.38, 1.6)], .06, (0, .06, 0), brass(), bev=.015); flat([(-.31, .1), (.31, .1), (.31, 1.56), (.21, 1.72), (0, 1.81), (-.21, 1.72), (-.31, 1.56)], (0, .06, .034), mat("#5b7480", glow=.16)); [box((.035, .9, .004), (x, .95, .037), mat("#8fa9b2", glow=.2), (0, 0, -24), 0) for x in (-.12, -.04)]; splat(.17, (.06, 1.28, .042), mat("#c22f26"), (0, 0, 12), 5, 5, mat("#5b7480", glow=.16))
def poster(n="poster_less", w=.62, h=.86): box((w+.08, h+.08, .035), (0, 0, .018), wood(DARK)); quad(w, h, (0, 0, .038), img(n))
# ================================================================ shared
def cabinet(chain=True):
    """The one nobody built. Closed, chained, taped, labelled as a feature."""
    c = mat("#cf6248"); d = mat("#a94a36")
    box((1.05, 1.25, .72), (0, .66, .36), d, bev=.02); box((1.1, .06, .78), (0, .03, .37), wood(DARK)); box((1.12, .1, .8), (0, 1.32, .37), mat("#e4d3ad"), bev=.025)
    for k in range(3): box((.94, .36, .05), (0, .27+k*.385, .735), c, bev=.018); box((.3, .05, .05), (0, .33+k*.385, .78), mat("#e4d3ad"))
    if chain:
        for (a, b) in (((-.55, 1.15), (.55, .3)), ((-.55, .3), (.55, 1.15))):
            for k in range(15): t = k/14; torus(.036, .01, (a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t, .83), mat("#8d9096", "metal"), (90 if k % 2 else 0, 0, math.degrees(math.atan2(b[1]-a[1], b[0]-a[0]))), 8, 4)
        box((.17, .15, .06), (0, .7, .87), brass(), bev=.015); torus(.05, .014, (0, .79, .87), mat("#8d9096", "metal"), (90, 0, 0), 10, 5, .5); box((.02, .05, .01), (0, .69, .905), mat("#2c1c0c"), bev=0)
    quad(.62, .24, (.12, 1.08, .79), img("qa_label"), (0, 0, 5), .006); quad(1.15, .13, (0, .16, .79), img("tape_warn"), (0, 0, -3), .006)
def printer_body():
    m = mat("#d8cbaa"); box((.8, .34, .6), (0, .17, 0), m, bev=.03); box((.84, .07, .64), (0, .37, 0), mat("#c2b48f"), bev=.02); box((.56, .05, .06), (0, .16, .29), mat("#1e1a22"), bev=0); box((.13, .06, .02), (.27, .28, .3), mat("#5fd08a", glow=1.2), bev=0)
def couch():
    m = mat("#5b6b58", "cloth"); s = mat("#6b7d66", "cloth")
    box((2.1, .28, .85), (0, .26, .43), m, bev=.035); box((2.1, .62, .22), (0, .62, .13), m, (-6, 0, 0), .035); [box((.22, .44, .85), (x*1.0, .46, .43), m, bev=.035) for x in (-1, 1)]; [box((.86, .17, .6), (x*.45, .46, .5), s, bev=.035) for x in (-1, 1)]; [cyl(.03, .12, (x*.95, .06, z), wood(DARK), 6) for x in (-1, 1) for z in (.1, .76)]
    box((.95, .05, .66), (-.42, .57, .5), mat("#b0553a", "cloth"), (0, 6, 3), .02); box((.9, .34, .04), (-.42, .4, .87), mat("#b0553a", "cloth"), (0, 6, 0), .015); [box((.9, .012, .045), (-.42, .3+k*.1, .895), mat("#e2c79a", "cloth"), (0, 6, 0), 0) for k in range(3)]     # Duff's blanket
    with at((.45, .57, .52), (0, -24, 0), 1.35): box((.17, .035, .075), (0, .02, 0), char(), bev=.012); [cyl(.024, .06, (x*.085, .012, .03), char(), 8, rot=(70, 0, 0)) for x in (-1, 1)]; [cyl(.013, .02, (x*.035, .045, .012), mat("#8d9096"), 8) for x in (-1, 1)]; [ball(.008, (.06+dx, .042, dz-.012), mat(c, glow=.7), seg=6, rings=4) for dx, dz, c in ((.012, 0, "#e23a24"), (-.012, 0, "#5fb3ff"), (0, .012, "#7ee07a"), (0, -.012, "#ffc542"))]
def coffee_corner():
    box((1.7, .06, .62), (0, .92, .31), wood(WAL), bev=.015); box((1.6, .88, .55), (0, .45, .29), mat("#6c5b49")); [box((.74, .7, .03), (x*.39, .46, .575), mat("#7d6a54")) for x in (-1, 1)]; [ball(.022, (x*.07, .5, .61), brass(), seg=6, rings=4) for x in (-1, 1)]
    with at((-.35, .95, .3)): c = mat("#a5402f", "metal"); box((.42, .5, .36), (0, .25, 0), c, bev=.03); box((.34, .2, .1), (0, .2, .17), mat("#241c22"), bev=0); cyl(.06, .13, (0, .13, .2), mat("#3a2418"), 10); box((.44, .05, .38), (0, .52, 0), brass()); [tube([(x, .55, 0), (x*1.5, .72+abs(x), .02), (x*.6, .84, 0)], .014, brass(), 5) for x in (-.1, .12)]; ball(.022, (.13, .4, .19), mat("#ffb432", glow=2), seg=6, rings=4); quad(.5, .19, (0, .4, .21), img("coffee"), (0, 0, -7), .004)
    for k in range(3): mug((.16+k*.12, .95, .3), ["#d9cfb8", "#3f5a66", "#b85c34"][k], 30+k*50, 1.1)
    with at((.62, .95, .3)): duck((0, 0, 0), 1.0, -30)
def coat_hooks():     # the three hooks, back where they belong
    box((1.5, .16, .05), (0, 0, .025), wood(WAL), bev=.015)
    for x, n in ((-.5, "hook_lint"), (0, "hook_guard"), (.5, "hook_budget")): tube([(x, -.03, .05), (x, -.07, .14), (x, -.02, .19), (x, .05, .18)], .016, brass(), 6); ball(.026, (x, .06, .18), brass(), seg=8, rings=5); quad(.36, .14, (x, .19, .03), img(n), thick=.012)
    with at((-.5, -.12, .15)): box((.34, .66, .09), (0, -.3, 0), mat("#4b4238", "cloth"), bev=.03); [box((.09, .56, .08), (x*.2, -.28, 0), mat("#4b4238", "cloth"), (0, 0, x*7), .02) for x in (-1, 1)]
def server_rack():
    box((.72, 2.05, .7), (0, 1.025, .35), char(), bev=.02)
    for k in range(9):
        box((.6, .16, .04), (0, .26+k*.205, .7), mat("#22252b")); [box((.022, .022, .012), (-.24+j*.05, .26+k*.205, .725), mat(["#5fd08a", "#5fd08a", "#ffb432", "#3fc6e6"][(k*j+k) % 4], glow=3), bev=0) for j in range(5)]; box((.18, .05, .012), (.17, .26+k*.205, .722), mat("#0f1115"), bev=0)
def parcels():
    q = random.Random(9)
    for p, s, r in (((0, 0, .5), (.7, .5, .6), 4), ((.05, .5, .46), (.5, .36, .46), -9), ((.75, 0, .42), (.5, .42, .5), 12), ((-.02, .86, .48), (.34, .24, .3), 20), ((-.72, 0, .5), (.44, .3, .44), -14)):
        with at(p, (0, r, 0)): box(s, (0, s[1]/2, 0), mat("#b08a5a")); box((.07, s[1]+.004, s[2]+.004), (0, s[1]/2, 0), mat("#cdb98e"), bev=0); splat(min(s)*.2, (s[0]*.27, s[1]*.55, s[2]/2+.004), mat(RED), seed=q.randint(0, 99), drops=3)
def bookshelf(w=1.0, h=2.1, seed=0, label=None):
    m = wood(WAL, True); [box((.06, h, .32), (x*(w/2-.03), h/2, .16), m) for x in (-1, 1)]; box((w+.08, .09, .38), (0, h, .17), m, bev=.02); box((w, .1, .34), (0, .05, .17), m); box((w-.08, h-.1, .02), (0, h/2, .02), wood(DARK, True), bev=0); q = random.Random(seed)
    for s in range(5):
        y = .1+s*(h-.15)/5
        if s: box((w-.1, .035, .3), (0, y, .16), wood(WAL))
        x = -w/2+.09
        while x < w/2-.16:
            t, hh = q.uniform(.035, .07), q.uniform(.2, .3)
            if q.random() < .1: x += .1
            box((t, hh, .19), (x+t/2, y+.02+hh/2, .17), mat(q.choice(BK)), (0, 0, q.choice((0, 0, 0, 4))), .004); x += t+.004
    if label: quad(.46, .175, (0, .1+(h-.15)*2/5, .335), img(label), (0, 0, 3), .004)
def pendant(L=1.2, c="#3f4a44"): cyl(.008, L, (0, -L/2, 0), char(), 5); lathe([(.3, -.26), (.26, -.17), (.1, -.06), (.05, 0), (0, 0)], (0, -L, 0), mat(c, "metal"), 18); cyl(.27, .01, (0, -L-.225, 0), mat("#ffd9a0", glow=5), 16)
def trophy_medal(): cyl(.17, .04, (0, .2, 0), mat("#3fae6c", "metal"), 20, rot=(90, 0, 0), bev=.008); prism([(-.02, -.2), (.03, -.1), (-.02, 0), (.04, .1), (-.01, .2), (.25, .2), (.25, -.2)], .06, (0, .2, 0), mat("#5a4632")); box((.3, .04, .12), (0, .02, 0), wood(DARK))
def trophy_ink(): lathe([(.09, 0), (.1, .04), (.1, .14), (.05, .18), (.05, .22), (.065, .23)], (0, 0, 0), mat("#3a2a5a"), 12); ball(.045, (0, .27, 0), mat("#241a3a"), seg=8, rings=6); quad(.2, .076, (0, .09, .103), img("source_us"), (0, 0, -4), .003)
def trophy_napkin(): box((.4, .32, .03), (0, .18, 0), wood(OAK), (-10, 0, 0)); quad(.33, .24, (0, .18, .018), img("napkin"), (-10, 0, 0))
def trophy_commit(): prism([(-.12, 0), (.12, 0), (.09, .06), (-.09, .06)], .12, (0, 0, 0), wood(DARK)); [tube(p, .016, mat("#5fd6c8", glow=1.6), 6) for p in ([(0, .05, 0), (0, .3, 0)], [(0, .14, 0), (.09, .22, 0), (.09, .32, 0)], [(0, .2, 0), (-.09, .27, 0)])]; [ball(.032, p, mat("#5fd6c8", glow=2.2), seg=8, rings=6) for p in ((0, .32, 0), (.09, .33, 0), (-.09, .28, 0), (0, .14, 0))]
