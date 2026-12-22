"""The studio the campaign's fights, studio days and title stand in: 14 x 14.6 m, 6.2 m to the roof."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props import *
W2, NZ, SZ, H = 7.0, -6.4, 8.2, 6.2
RING_Z = .2      # arena.gd FIGHT
PIVOT = {"pendulum": (-4.25, 1.52, NZ+.24), "bugbag": (-5.25, 3.35, NZ+1.35)}
def shell():
    fl = ["#7a4f33", "#6e462d", "#83573a", "#74492f"]; q = random.Random(2)
    with grp("room"):
        n = 28; w = (2*W2)/n
        for k in range(n):      # planks run away from the camera
            z = NZ; x = -W2+w*(k+.5)
            while z < SZ+1.4:
                L = q.uniform(2.2, 3.8); L = min(L, SZ+1.4-z); quad(w-.014, L-.014, (x, 0, z+L/2), mat(fl[q.randrange(4)], "woodz"), (-90, 0, 0)); z += L
        quad(2*W2, SZ+1.4-NZ, (0, -.012, (SZ+1.4+NZ)/2), mat("#1d130e"), (-90, 0, 0))
        wall = mat("#b9a582", grain=.7); dado = wood("#6a452e", True)
        def side(L, p, rot, holes=()):
            """A plaster wall with a wood dado; holes: (x0, x1, y0, y1) in the wall's own coordinates."""
            with at(p, rot):
                xs = sorted({-L/2, L/2, *[h for o in holes for h in o[:2]]})
                for a, b in zip(xs, xs[1:]):
                    o = [h for h in holes if h[0] <= a+.01 and h[1] >= b-.01]; ys = [(1.05, H)] if not o else [(1.05, o[0][2]), (o[0][3], H)]
                    for y0, y1 in ys:
                        if y1-y0 > .02: quad(b-a, y1-y0, ((a+b)/2, (y0+y1)/2, 0), wall)
                    full = o and o[0][2] < .1
                    if not full: quad(b-a, 1.05, ((a+b)/2, .525, .02), dado); box((b-a, .07, .06), ((a+b)/2, 1.07, .03), wood(WAL), bev=.01); box((b-a, .16, .05), ((a+b)/2, .08, .035), wood(DARK), bev=.01)
        side(2*W2, (0, 0, NZ), (0, 0, 0), [(-1.35, 1.35, 1.35, 5.0)])
        side(SZ+1.4-NZ, (-W2, 0, (SZ+1.4+NZ)/2), (0, 90, 0), [(-2.2, -.4, 1.4, 4.2), (.4, 2.2, 1.4, 4.2)]); side(SZ+1.4-NZ, (W2, 0, (SZ+1.4+NZ)/2), (0, -90, 0), [(-5.45, -3.05, 0, 2.75)])
        quad(2*W2, SZ+1.4-NZ, (0, H, (SZ+1.4+NZ)/2), wood("#4a3226"), (90, 0, 0))
        for z in (-5.2, -2.4, .4, 3.2, 6.0): box((2*W2, .34, .24), (0, H-.2, z), wood("#5a3b28"), bev=.03)
        for x in (-3.5, 3.5): box((.2, .26, SZ+1.4-NZ), (x, H-.44, (SZ+1.4+NZ)/2), wood("#5a3b28"), bev=.03)
        for x in (-W2+.12, -2.0, 2.0, W2-.12): box((.22, H, .16), (x, H/2, NZ+.08), wood("#5a3b28", True), bev=.02)
        # the big window: arched head, night outside
        quad(2.7, 3.75, (0, 3.2, NZ-.12), img("night", 1.15))
        for x in (-1.35, 1.35): box((.14, 3.75, .3), (x, 3.17, NZ), wood(WAL, True))
        for x in (-.45, .45): box((.05, 3.6, .08), (x, 3.17, NZ-.04), wood(WAL, True), bev=.008)
        for y in (2.25, 3.15, 4.05): box((2.6, .05, .08), (0, y, NZ-.04), wood(WAL), bev=.008)
        box((3.0, .1, .42), (0, 1.32, NZ+.12), wood(WAL)); arch = [(-1.42, 0)]+[(-math.cos(math.pi*k/10)*1.3, .1+math.sin(math.pi*k/10)*.86) for k in range(11)]+[(1.42, 0), (1.42, 1.15), (-1.42, 1.15)]
        prism(arch[::-1], .12, (0, 3.98, NZ+.02), wood(WAL)); box((2.98, .16, .3), (0, 5.12, NZ+.05), wood(WAL))
        for zc in (1.6-1.3, 1.6+1.3):      # west windows
            with at((-W2, 0, zc), (0, 90, 0)):
                quad(1.8, 2.8, (0, 2.8, -.1), img("night", .8)); [box((.1, 2.9, .2), (x, 2.8, 0), wood(WAL, True)) for x in (-.92, .92)]; [box((1.9, .06, .1), (0, y, -.02), wood(WAL), bev=.01) for y in (2.1, 2.8, 3.5)]; box((.05, 2.8, .08), (0, 2.8, -.03), wood(WAL, True), bev=.01); box((2.1, .1, .34), (0, 1.36, .08), wood(WAL)); box((2.1, .12, .24), (0, 4.24, .05), wood(WAL))
        # shipping door, east
        with at((W2, 0, -2.65), (0, -90, 0)):
            for k in range(11): box((2.4, .235, .07), (0, .13+k*.245, -.04), mat("#59656a", "metal"), bev=.02)
            [box((.16, 2.9, .2), (x, 1.42, .02), wood(DARK, True)) for x in (-1.27, 1.27)]; box((2.8, .26, .32), (0, 2.86, .05), wood(DARK)); quad(1.3, .5, (0, 3.32, .03), img("dock", .35), thick=.03)
    with grp("n"):      # the ring: one big dark rug in the middle of the open floor, where every fight happens
        for r, y, c in ((3.8, .016, "#8c7446"), (3.68, .02, "#26343a"), (2.16, .024, "#8c7446"), (2.1, .028, "#2b3b41")): cyl(r, y, (0, y/2+.001, RING_Z), mat(c, "cloth"), 72)
        Z = 6.1      # the crew's old rug, by the couch
        box((6.4, .02, 2.5), (0, .01, Z), mat("#8a6a46", "cloth"), bev=0); box((6.16, .026, 2.26), (0, .012, Z), mat("#4a2f2c", "cloth"), bev=0); box((5.8, .03, 1.9), (0, .013, Z), mat("#573733", "cloth"), bev=0)
        for x in (-3.2, 3.2):
            for k in range(20): box((.16, .012, .03), (x+(.08 if x > 0 else -.08), .008, Z-1.19+k*.125), mat("#c9b184", "cloth"), bev=0)
def north():
    ink = mat("#b02a20")
    with grp("n"):
        # ---- Vig, x -4.6..-2.1
        with at((-3.0, 0, NZ+.95)):
            vig_desk(1.7)
            with at((.1, .81, .36)): vig_button()
            with at((-.62, .81, .3), (0, 12, 0)): banker_lamp()
            stack_paper((.6, .81, .24), 6); stack_paper((.6, .81, .57), 6); box((.02, .02, .2), (.38, .82, .5), brass())
            for k in range(3): mug((-.36+k*.11, .81, .62), "#d9cfb8", 90)
        with at((-3.05, 0, NZ+.16), (0, -6, 0)): wing_chair()
        with at((-4.25, 0, NZ+.06)): launch_clock()
        with at((-3.05, 2.42, NZ+.02)): schedule(1.95)
        with at((-3.0, .0, NZ+2.65)): compass_inlay(.5)
        # ---- Blitzo, x -7..-4.8
        with at((-6.05, 0, NZ+.12), (0, 8, 0)): blitzo_desk(1.35)
        with at((-6.1, 1.98, NZ+.02)): stamp_rack()
        q = random.Random(12)
        for k, (x, y) in enumerate(((-6.75, 2.75), (-6.4, 2.95), (-5.95, 2.72), (-5.5, 2.9), (-6.62, 3.35), (-6.15, 3.42), (-5.65, 3.4), (-5.0, 2.7), (-5.1, 3.25), (-6.4, 3.9), (-5.75, 3.95))): pinned(f"stamped{k % 5}", .33, q.uniform(-16, 16), (x, y, NZ+.02+k*.002))
        with at((-5.0, 0, NZ+1.05), (0, 0, 0)):
            with at((-.95, 0, 1.0)): ink_pad()
            with at((-.95, .12, 1.0), (0, 0, 7)): stamp(1.28)
            with at((-.05, 0, .05)): tape_tower()
        with at((-6.35, 0, NZ+3.35), (0, 50, 0)): tipped_chair()
        splat(.3, (-5.35, 4.55, NZ+.03), ink, (0, 0, 20), 5, 6, mat("#b9a582", grain=.7)); splat(.2, (-6.55, 4.6, NZ+.03), ink, (0, 0, 70), 6); splat(.26, (-W2+.03, 2.6, NZ+1.3), ink, (0, 90, 10), 8, 6, mat("#b9a582", grain=.7)); splat(.24, (-4.9, H-.03, NZ+1.9), ink, (90, 0, 0), 10); splat(.17, (-4.72, 1.75, NZ+.03), ink, (0, 0, 0), 13)
        paw_trail([(-5.95+.55*k+(.09 if k % 2 else -.09)*.6, .016, NZ+2.75+.17*k+(.1 if k % 2 else -.1), -90, -70, 0) for k in range(5)], ink)                         # across the floor...
        paw_trail([(-6.93+0*k, 1.2+k*.33, NZ+2.0+(.1 if k % 2 else -.1), 0, 90, 0) for k in range(9)], ink)                  # ...and straight up the wall
        # ---- Draper, x -1.5..1.5, under the window
        with at((-1.05, 0, NZ+.75), (0, 14, 0)): dress_form()
        with at((.18, 0, NZ+.45), (0, -4, 0)): drafting_table()
        with at((1.28, 0, NZ+.95), (0, -30, 0)): bar_cart()
        scarf_cloth([(-1.72, 5.35, NZ+.3), (-1.2, 5.13, NZ+.32), (-.55, 5.3, NZ+.34), (.1, 5.1, NZ+.32), (.75, 5.28, NZ+.34), (1.3, 5.14, NZ+.33), (1.5, 4.7, NZ+.3), (1.44, 4.2, NZ+.32), (1.55, 3.72, NZ+.3)], .24)
        with at((1.78, 0, NZ+.3), (0, -16, 0)): mirror()
        # ---- Torque, x 2.2..4.5
        with at((3.3, 0, NZ+.3)):
            inspect_bench(1.75)
            with at((0, .83, 0)): magnifier((.62, 0, .16), (.06, .5, .5), .27)
        with at((3.25, 2.3, NZ+.02)): evidence_board(2.1, 1.3)
        with at((2.32, 0, NZ+.95), (0, 6, 0), .86): dish()
        with at((3.15, 0, NZ+1.6)): stool()
        with at((4.4, 0, NZ+.62)): crate((0, 0, 0), .42, .32, .44, rot=6); crate((.02, .32, 0), .42, .32, .44, rot=-5); crate((-.01, .64, 0), .42, .32, .44, rot=9)
        for k, (x, z) in enumerate(((2.75, NZ+2.35), (3.6, NZ+2.2))):
            with at((x, 0, z), (0, 20-k*30, 0)): prism([(-.13, 0), (.13, 0), (0, .26)], .02, (0, .0, -.03), mat("#c9992e")); quad(.17, .17, (0, .09, .0), img(f"ev{k+1}"), (-14, 0, 0), .004)
        # ---- Claude, x 4.7..7
        with at((5.85, 0, NZ+.28)):
            fix_bench(2.05)
            with at((-.02, .84, 0)): screens()
            with at((-.78, .84, .58)): mug_pyramid(4)
            with at((.86, .84, .52)): patched_lamp()
        with at((5.85, 2.55, NZ+.02)): pegboard(1.8, .8)
        cables((5.6, 1.45, NZ+.12), (5.3, H-.5, NZ+.25), 5); box((.26, .16, .1), (5.42, 3.6, NZ+.16), mat("#a3a6aa")); box((.22, .1, .12), (5.36, 4.5, NZ+.18), mat("#c9502e", "metal"), (0, 0, 14))
        with at((6.62, 0, NZ+1.5)): bin_of_tries()
        with at((5.35, 0, NZ+1.62)): stool(.5, "#b0603a")
        for k in range(5): duck((4.98+k*.2, 3.05, NZ+.09), .72, (-1)**k*10+(150 if k == 3 else 0))
        box((1.25, .05, .22), (5.4, 3.02, NZ+.12), wood(OAK))
        # ---- west: the cabinet nobody built; east: shipping, the server closet
        with at((-W2+.06, 0, -2.75), (0, 90, 0)): cabinet()
        with at((-W2+.5, 1.38, -2.8), (0, 90, 0)): printer_body()
        P = [(-W2+.82, 1.5, -2.50), (-W2+1.02, 1.32, -2.45), (-W2+1.05, .9, -2.40), (-W2+1.02, .4, -2.36), (-W2+1.2, .05, -2.30), (-W2+1.45, .03, -2.22)]      # short of the fight camera's edge: a loose end of paper there looked like a mistake
        for a, b in zip(P, P[1:]):
            bm = bmesh.new(); v = [bm.verts.new(q) for q in ((a[0], a[1], a[2]+.21), (b[0], b[1], b[2]+.21), (b[0], b[1], b[2]-.21), (a[0], a[1], a[2]-.21))]; bm.faces.new(v); bm.faces.new([bm.verts.new(x.co-Vector((.006, .006, 0))) for x in v][::-1]); emit(bm, mat(PAPER), Matrix.Identity(4))
        with at((W2-.1, 0, .35), (0, -90, 0)): server_rack()
        with at((W2-.95, 0, -1.05), (0, -76, 0)): parcels()
        with at((-W2+.06, 0, 4.4), (0, 90, 0)): bookshelf(1.5, 2.3, 4, "source_us")
        with at((W2-.06, 0, 2.2), (0, -90, 0)): bookshelf(1.6, 2.3, 7)
        with at((W2-.02, 2.2, 4.4), (0, -90, 0)): poster("poster_less", .9, 1.25)
        for x, z in ((-3.0, -3.1), (3.0, -3.1), (0, 1.4), (-4.4, 2.6), (4.4, 2.6)):
            with at((x, H-.5, z)): pendant(.75)
    with grp("pendulum"):
        with at(PIVOT["pendulum"]): pendulum()
    with grp("bugbag"):
        with at(PIVOT["bugbag"]): bug_bag()
    with grp("n"): tube([PIVOT["bugbag"], (PIVOT["bugbag"][0], H-.4, PIVOT["bugbag"][2])], .012, char(), 5)
def south():
    with grp("s"):
        wall = mat("#b9a582", grain=.7); quad(2*W2, H-1.05, (0, (H+1.05)/2, SZ), wall, (0, 180, 0)); quad(2*W2, 1.05, (0, .525, SZ-.02), wood("#6a452e", True), (0, 180, 0)); box((2*W2, .07, .06), (0, 1.07, SZ-.03), wood(WAL), bev=.01)
        with at((0, 0, SZ), (0, 180, 0)):      # x is mirrored from here on: +x is screen left when you look at it
            box((1.15, 2.35, .08), (0, 1.17, .04), wood(DARK, True)); box((.98, 2.2, .06), (0, 1.1, .08), wood("#7a4c2f", True)); [box((.7, .72, .03), (0, y, .115), wood("#6a4129", True)) for y in (.55, 1.55)]; quad(.6, .5, (0, 1.62, .135), mat("#30466a", glow=.7)); ball(.045, (.4, 1.05, .16), brass(), seg=10, rings=7)
            with at((-3.5, 0, .1)): couch()
            with at((3.4, 0, .02)): coffee_corner()
            with at((1.55, 1.72, .02)): coat_hooks()
            with at((3.45, 2.45, .02)): box((1.36, .95, .03), (0, 0, .01), wood(DARK)); quad(1.28, .87, (0, 0, .03), img("incident"))
            box((1.9, .06, .28), (-3.5, 1.78, .14), wood(WAL)); [box((.05, .2, .2), (-3.5+x, 1.67, .1), brass()) for x in (-.75, .75)]
            with at((-5.6, 0, .3), (0, 12, 0)): bookshelf(1.0, 2.1, 11)
            with at((-1.85, 0, .45)): cyl(.16, .3, (0, .15, 0), mat("#8a5a3a"), 12, .2); [tube([(0, .28, 0), (math.cos(a)*.16, .75, math.sin(a)*.16), (math.cos(a)*.42, .95+.12*(k % 3), math.sin(a)*.42)], [.012, .03, .006], mat("#4f6b45"), 5) for k, a in enumerate([j*.9 for j in range(8)])]
    for k, f in enumerate((trophy_medal, trophy_ink, trophy_napkin, trophy_commit)):
        with grp(f"trophy{k+1}"):
            with at((3.5+.7-k*.47, 1.81, SZ-.14), (0, 180, 0)): f()
def lights():
    N = NZ
    area((0, H-.6, -.5), (0, 0, -.5), (9, 9), "#ffd8ae", 105); area((0, 4.4, 4.6), (0, 0, -1.5), (6, 2), "#ffdcb8", 80)
    area((0, 3.3, N+.3), (0, .2, -1), (2.4, 3.4), "#7f9fe0", 60); [area((-W2+.2, 2.8, z), (0, .2, z), (1.6, 2.6), "#7f9fe0", 14) for z in (.3, 2.9)]
    for x, z in ((-3.0, -3.1), (3.0, -3.1), (0, 1.4), (-4.4, 2.6), (4.4, 2.6)): lamp((x, H-1.6, z), "#ffc98a", 105 if z < 0 else 80, .12, 110, (x, 0, z-.3))
    lamp((-3.6, 1.1, N+1.35), "#ffd890", 7); lamp((-3.0, 2.55, N+.55), "#ffd9a0", 6); lamp((-6.0, 2.3, N+.9), "#ff9a78", 13); lamp((3.4, 1.35, N+.95), "#bfeee0", 7); lamp((3.25, 3.15, N+.7), "#ffe3b8", 11); lamp((5.8, 1.5, N+1.1), "#8fc4ff", 12); lamp((6.95-.3, 1.55, N+.95), "#ffcf8a", 5); lamp((5.9, 3.2, N+.6), "#ffd9a8", 6)
    lamp((-1.0, 3.0, N+1.7), "#ffe2b8", 60, .1, 46, (-.9, 1.1, N+.7)); lamp((W2-1.1, 1.4, .35), "#7fd8d0", 4); lamp((-W2+1.1, 2.4, -2.75), "#ffb070", 9)
    with at((0, 0, SZ), (0, 180, 0)): lamp((-3.5, 2.8, .7), "#ffd9a0", 26); lamp((3.4, 3.2, .7), "#ffd9a0", 22); lamp((.6, 2.9, .7), "#ffcf98", 20)
def world(c="#2a2430", k=.5):
    w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (*lin(c), 1); w.node_tree.nodes["Background"].inputs[1].default_value = k
def build(): reset(); shell(); north(); south(); lights(); world()
SETS = {"room": (2048, ["room"], 1.0), "props": (4096, ["n", "pendulum", "bugbag", "s", "trophy1", "trophy2", "trophy3", "trophy4"], 1.9)}
DENS = lambda n: .35 if n.startswith(("#8a6a46|cloth", "#4a2f2c|cloth", "#573733|cloth", "#26343a|cloth", "#2b3b41|cloth", "#8c7446|cloth")) else 1.0
