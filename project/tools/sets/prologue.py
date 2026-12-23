"""The same studio on the prologue's smaller stage (8 x 5.8 m of play). Every mark the foxes walk to, the boards,
the cabinet and the camera cuts stay where they were; only what stands against the walls changed."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props import *
from office import world
N, S, H = -2.78, 8.3, 4.1
def build():
    reset(); q = random.Random(2); fl = ["#a67550", "#9a6a47", "#b07f59", "#a06f4b"]; ink = mat("#b02a20")
    with grp("room"):
        w = 8.2/20
        for k in range(20):
            z = N; x = -4.1+w*(k+.5)
            while z < S:
                L = min(q.uniform(1.8, 3.2), S-z); quad(w-.012, L-.012, (x, 0, z+L/2), mat(fl[q.randrange(4)], "woodz"), (-90, 0, 0)); z += L
        quad(8.2, S-N, (0, -.01, (S+N)/2), mat("#3a271b"), (-90, 0, 0)); wall = mat("#cfbd99", grain=.6); dado = wood("#8a5f3f", True)
        def side(L, p, rot, hole=None):
            with at(p, rot):
                if hole: a, b, c, d = hole; quad(a+L/2, H-.95, ((a-L/2)/2, (H+.95)/2, 0), wall); quad(L/2-b, H-.95, ((b+L/2)/2, (H+.95)/2, 0), wall); quad(b-a, c-.95, ((a+b)/2, (c+.95)/2, 0), wall); quad(b-a, H-d, ((a+b)/2, (H+d)/2, 0), wall)
                else: quad(L, H-.95, (0, (H+.95)/2, 0), wall)
                quad(L, .95, (0, .475, .015), dado); box((L, .06, .05), (0, .96, .025), wood(WAL), bev=.01); box((L, .14, .04), (0, .07, .03), wood(DARK), bev=.01)
        side(8.2, (0, 0, N), (0, 0, 0), (-2.1, -.2, 1.2, 2.75)); side(S-N, (-4.0, 0, (S+N)/2), (0, 90, 0)); side(S-N, (4.0, 0, (S+N)/2), (0, -90, 0)); side(8.2, (0, 0, S), (0, 180, 0))
        quad(8.2, S-N, (0, H, (S+N)/2), wood("#6d4a34"), (90, 0, 0)); [box((8.2, .24, .2), (0, H-.14, z), wood("#7a5239"), bev=.025) for z in (-1.4, 1.0, 3.4, 5.8)]
        quad(1.9, 1.55, (-1.15, 1.975, N-.1), img("dawn", 1.5)); [box((.09, 1.6, .16), (x, 1.975, N), wood(WAL, True)) for x in (-2.1, -.2)]; box((.05, 1.55, .06), (-1.15, 1.975, N-.03), wood(WAL, True), bev=.008); box((1.9, .05, .06), (-1.15, 2.05, N-.03), wood(WAL), bev=.008); box((2.15, .09, .22), (-1.15, 1.19, N+.05), wood(WAL)); box((2.15, .1, .16), (-1.15, 2.8, N+.02), wood(WAL))
    with grp("n"):
        box((4.3, .02, 2.7), (.25, .01, .85), mat("#b79a63", "cloth"), bev=0); box((4.12, .026, 2.52), (.25, .012, .85), mat("#4e6058", "cloth"), bev=0); box((3.8, .03, 2.2), (.25, .013, .85), mat("#586c63", "cloth"), bev=0)
        # Vig: clock, desk, the button; the schedule on the wall by his shoulder
        with at((-3.62, 0, N+.03), k=.92): launch_clock(1.0)
        with at((-3.62, 1.4, N+.24), k=.92): pendulum()
        with at((-2.35, 0, N+.22), k=(.88, 1.0, .95)):
            vig_desk(1.75)
            with at((.12, .81, .4)): vig_button()
            with at((-.62, .81, .32), (0, 10, 0)): banker_lamp()
            stack_paper((.62, .81, .26), 5); stack_paper((.62, .81, .58), 5)
        with at((-3.98, 2.35, -1.0), (0, 90, 0)): schedule(1.7)
        # Torque: board, bench, glass, the light on trial
        with at((.72, 1.84, N+.01)): evidence_board(1.42, .95)
        with at((.68, 0, N+.06), k=(.86, 1.0, .92)):
            inspect_bench(1.7)
            with at((0, .83, 0), k=.82): magnifier((.72, 0, .2), (.05, .44, .56), .24)
        with at((-.42, 0, N+.42), (0, 8, 0), .72): dish()
        # Claude: the bench and its fourth leg, screens, the mugs, the lamp fixed with a lamp
        with at((2.28, 0, N+.05), k=(.8, 1.0, .92)):
            fix_bench(2.0)
            with at((-.02, .84, .02), k=(1.0, .84, .9)): screens()
            with at((-.74, .84, .6), k=(1.2, 1, 1)): mug_pyramid(3)
            with at((.86, .84, .5), k=.85): patched_lamp()
        cables((2.2, 1.3, N+.1), (2.0, H-.2, N+.12), 5); box((.24, .13, .08), (2.08, 2.75, N+.1), mat("#a3a6aa"))
        # Blitzo: QA desk on the left wall, papers up the plaster, prints up to the roof
        with at((-3.97, 0, .8), (0, 90, 0)): blitzo_desk(1.5)
        with at((-3.98, 1.62, .75), (0, 90, 0)): stamp_rack()
        for k, (z, y) in enumerate(((.05, 2.25), (.45, 2.42), (.9, 2.28), (1.32, 2.45), (1.7, 2.2), (.2, 2.8), (.72, 2.9), (1.25, 2.95))): pinned(f"stamped{k % 5}", .3, 0, (-3.97+k*.002, y, z)) if False else None
        with at((-3.98, 0, 0), (0, 90, 0)):
            for k, (x, y) in enumerate(((-.0, 2.3), (-.42, 2.45), (-.85, 2.3), (-1.25, 2.5), (-1.62, 2.25), (-.2, 2.9), (-.72, 2.95), (-1.2, 3.0))): pinned(f"stamped{k % 5}", .3, q.uniform(-16, 16), (x, y, .004+k*.002))
            splat(.24, (-1.75, 3.1, .01), ink, (0, 0, 15), 5, 6, mat("#cfbd99", grain=.6)); splat(.16, (-1.95, 1.55, .01), ink, (0, 0, 60), 6); paw_trail([(-2.3+(.09 if k % 2 else -.09), .5+k*.33, .035 if k < 2 else .012, 0, 0, 0) for k in range(11)], ink)
        with at((-3.5, 0, -.42), (0, 0, 7)): stamp(.72)
        with at((-3.68, 0, 1.92)): tape_tower()
        # shared: the coffee nobody trusts, the count nobody believes; Draper has only ever left a scarf
        with at((3.97, 0, 2.35), (0, -90, 0)): coffee_corner()
        with at((3.98, 2.35, 2.3), (0, -90, 0)): box((1.36, .95, .03), (0, 0, .01), wood(DARK)); quad(1.28, .87, (0, 0, .03), img("incident"))
        scarf_cloth([(-2.12, 2.92, N+.1), (-1.96, 2.4, N+.12), (-2.04, 1.9, N+.12), (-1.95, 1.5, N+.12)], .17)
        with at((0, 0, S), (0, 180, 0)):
            box((1.15, 2.35, .08), (0, 1.17, .04), wood(DARK, True)); box((.98, 2.2, .06), (0, 1.1, .08), wood("#9a6540", True)); quad(.6, .5, (0, 1.62, .115), mat("#c9d3dc", glow=1)); ball(.045, (.4, 1.05, .14), brass(), seg=10, rings=7)
            with at((-2.6, 0, .02)): bookshelf(1.2, 2.2, 3)
            with at((2.5, 0, .1)): couch()
        for x, z in ((-1.6, .4), (1.6, .4)):
            with at((x, H-.15, z)): pendant(.35)
    area((0, H-.5, 1.6), (0, 0, .6), (6.5, 5), "#fff0dc", 185); area((0, 3.2, 6.8), (0, .8, -1.5), (6, 2.4), "#fff2e2", 150); area((-1.15, 2.0, N+.15), (-.8, .2, 1.4), (1.8, 1.5), "#ffe3c4", 46)
    lamp((-2.9, 1.1, N+.75), "#ffd890", 5); lamp((.7, 1.25, N+.62), "#bfeee0", 4); lamp((2.2, 1.35, N+.8), "#9fccff", 6); lamp((.7, 2.75, N+.6), "#ffe3b8", 9); world("#cbbfae", .32)
SETS = {"prologue_room": (2048, ["room"], 1.0), "prologue_props": (4096, ["n"], 1.8)}
DENS = lambda n: .35 if n.startswith(("#b79a63|cloth", "#4e6058|cloth", "#586c63|cloth")) else 1.0
