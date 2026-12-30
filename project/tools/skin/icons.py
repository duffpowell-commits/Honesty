"""Makes the map's icons and Duff's dialogue picture out of the studio's own kit (tools/sets/setlib.py), path-traced.
From project/:  python3 tools/skin/icons.py [name ...]   (needs bpy) -> skin/icons/<name>.png, skin/duff.png"""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sets"))
import setlib as L
from setlib import *
L.EDGE = .03
GOLD = "#d79a3e"; RED = "#c8372c"; CREAM = "#efe2c4"; DARK = "#4a2c1b"; OAK = "#8a5a34"; IRON = "#5c6068"; TEAL = "#3aa7a0"; GREEN = "#3fae6c"; PLUM = "#8d58c4"
def metal(c=GOLD): return mat(c, "metal")
def paint(c): return mat(c)
def wood(c=OAK): return mat(c, "wood")

def curve(pts, n=6):
    """A smooth run through the points (Catmull-Rom), so a bent tube has no corners."""
    P = [pts[0], *pts, pts[-1]]; out = []
    for i in range(1, len(P)-2):
        for k in range(n):
            t = k/n; out.append(tuple(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3) for a, b, c, d in zip(P[i-1], P[i], P[i+1], P[i+2])))
    return out+[pts[-1]]

def bend(pts, r, m, sides=14):
    """setlib's tube() for a run that stays flat to the camera: its seam never flips over."""
    bm = bmesh.new(); P = [Vector(q) for q in pts]; n = len(P); rings = []
    for k in range(n):
        t = (P[min(k+1, n-1)]-P[max(k-1, 0)]).normalized(); a = Vector((0, 0, 1)).cross(t).normalized(); b = t.cross(a); rr = r[k] if hasattr(r, "__len__") else r
        rings.append([bm.verts.new(P[k]+(a*math.cos(2*math.pi*j/sides)+b*math.sin(2*math.pi*j/sides))*rr) for j in range(sides)])
    for A, B in zip(rings, rings[1:]):
        for j in range(sides): bm.faces.new((A[j], A[(j+1) % sides], B[(j+1) % sides], B[j]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return emit(bm, m, Matrix.Identity(4), True)

def hammer():
    cyl(.045, 1.15, (0, -.12, 0), wood("#b27a45"), 10, bev=.01); box((.44, .2, .2), (.02, .44, 0), metal(IRON), bev=.04); cyl(.12, .1, (.27, .44, 0), metal("#8b9098"), 14, rot=(0, 0, 90), bev=.02)
    prism([(-.2, .36), (-.2, .52), (-.42, .40), (-.42, .37)], .16, (0, 0, 0), metal(IRON), bev=.01)
def stamp():
    lathe([(.30, -.62), (.31, -.5), (.27, -.42), (.12, -.34), (.085, -.1), (.1, .12), (.19, .26), (.21, .4), (.15, .52), (0, .56)], (0, 0, 0), paint(RED), 20); cyl(.315, .05, (0, -.5, 0), metal(), 22); cyl(.29, .06, (0, -.64, 0), paint("#2a1512"), 20)
def bug(c, k=1.0):
    ball(.4, (0, -.06, 0), paint(c), (1, 1.12, .62), seg=20, rings=12); ball(.2, (0, .46, .04), paint(DARK), (1.15, .8, .9), seg=16, rings=10); box((.02, .84, .04), (0, -.08, .235), paint(DARK), bev=.004)
    for s in (-1, 1):
        ball(.062, (s*.1, .5, .19), mat("#ffd86b", glow=1.4), seg=10, rings=6); tube([(s*.09, .58, .05), (s*.16, .74, .06), (s*.30, .78, .06)], .022, paint(DARK))
        for y, up in ((.2, .16), (-.08, .0), (-.34, -.18)): tube([(s*.32, y, .02), (s*.55, y+up*.5+.05, .1), (s*.68, y+up-.08, .02)], .035, paint(DARK))
        for x, y, r in ((.19, .12, .075), (.17, -.22, .09)): cyl(r, .03, (s*x, y, .235), paint(DARK), 12, rot=(90, 0, 0))
def crown(p, k=1.0):
    with at(p, (8, 0, 0), k):
        pts = [(-.3, 0), (.3, 0), (.36, .3), (.17, .14), (0, .38), (-.17, .14), (-.36, .3)]; prism(pts, .12, (0, 0, 0), metal(), bev=.012)
        for x, y in ((-.36, .32), (0, .4), (.36, .32)): ball(.05, (x, y, 0), paint(RED), seg=10, rings=6)
def coin(p, rot=(0, 0, 0)):
    with at(p, rot): cyl(.3, .085, (0, 0, 0), metal(), 26, bev=.014); cyl(.22, .02, (0, .045, 0), metal("#f0c065"), 22)

def start():      # Vig's compass
    cyl(.6, .14, (0, 0, 0), metal(), 30, rot=(90, 0, 0), bev=.03); cyl(.48, .03, (0, 0, .075), paint(CREAM), 28, rot=(90, 0, 0)); torus(.1, .03, (0, .7, 0), metal(), rot=(90, 0, 0))
    with at((0, 0, .11), (0, 0, -32)): prism([(-.09, 0), (0, -.02), (.09, 0), (0, .4)], .03, (0, 0, 0), paint(RED)); prism([(-.09, 0), (0, -.4), (.09, 0), (0, .02)], .03, (0, 0, 0), paint(IRON)); ball(.05, (0, 0, .02), metal(), seg=10, rings=6)
def battle():     # Claude's hammer across Blitzo's stamp, and what happens when they meet
    splat(.66, (0, 0, -.35), paint("#8e2119"), seed=5, drops=0)
    with at((0, 0, .0), (0, 0, 42)): stamp()
    with at((0, .02, .42), (0, 0, -42)): hammer()
def hook():       # one of the three brass hooks by the door
    prism([(-.3, .2), (.1, .2), (.1, .78), (-.3, .78)], .09, (0, 0, -.1), wood(OAK), bev=.03); [cyl(.045, .05, (-.1, y, -.03), metal("#f0c065"), 10, rot=(90, 0, 0)) for y in (.68, .3)]
    bend(curve([(-.1, .5, -.02), (-.1, .47, .12), (-.1, .2, .16), (-.09, -.18, .16), (.03, -.42, .16), (.24, -.48, .16), (.42, -.36, .16), (.47, -.14, .16)]), .085, metal(), 14); ball(.13, (.47, -.08, .16), metal("#f0c065"), seg=18, rings=10)
def rest():       # coffee, at your own risk
    lathe([(.3, -.5), (.36, -.46), (.38, .2), (.36, .24), (.33, .2), (.32, .12), (0, .12)], (-.08, 0, 0), paint(TEAL), 24); cyl(.325, .03, (-.08, .13, 0), paint("#3a1d10"), 22); torus(.2, .055, (.33, -.12, 0), paint(TEAL), rot=(90, 0, 0), seg=20, sides=8)
    for x, d in ((-.2, 0), (.04, .08)):
        q = curve([(x, .30+d, 0), (x+.07, .42+d, 0), (x-.03, .56+d, 0), (x+.05, .70+d, 0)]); bend(q, [.012+.035*math.sin(math.pi*k/(len(q)-1)) for k in range(len(q))], mat(CREAM, glow=.9), 8)
def cache():
    for k in range(4): coin((-.2+[.0, .03, -.02, .02][k], -.46+k*.09, 0), (0, k*20, 0))
    for k in range(2): coin((.33, -.46+k*.09, .22), (0, 40*k, 0))
    coin((.12, .22, .12), (66, 0, -14))
def event():
    bend(curve([(-.27, .30, 0), (-.23, .48, 0), (-.08, .61, 0), (.11, .60, 0), (.26, .47, 0), (.27, .28, 0), (.14, .12, 0), (.02, -.02, 0), (0, -.26, 0)]), .11, paint(PLUM), 14); ball(.11, (-.27, .30, 0), paint(PLUM), seg=16, rings=10); ball(.11, (0, -.26, 0), paint(PLUM), seg=16, rings=10); ball(.14, (0, -.56, 0), metal(), seg=18, rings=12)
def stairs():
    for k in range(4): box((.34, .2+.26*k, .62), (-.51+k*.34, -.55+(.2+.26*k)/2, 0), wood(DARK), bev=.015); box((.38, .05, .68), (-.51+k*.34, -.55+.2+.26*k+.02, 0), wood("#b27a45"), bev=.01)
    prism([(-.07, 0), (.07, 0), (.07, .22), (.18, .22), (0, .42), (-.18, .22), (-.07, .22)], .09, (-.38, .12, .1), metal(), bev=.012)
def mid(): bug("#4f8f4a")
def boss():
    bug(RED); crown((0, .62, .1), .8)
def light():      # a lamp that says yes
    box((.66, 1.36, .3), (0, 0, -.1), paint("#39423e"), bev=.05); [cyl(.2, .05, (0, y, .08), paint("#1d3a2b"), 20, rot=(90, 0, 0)) for y in (.44, 0)]; ball(.2, (0, -.44, .08), mat("#35d67c", glow=1.0), (1, 1, .6), seg=20, rings=12)
    for y in (.44, 0, -.44): torus(.205, .026, (0, y, .09), metal(), rot=(90, 0, 0), seg=24)
def duff():       # his door, from inside: he talks through it
    glass = mat("#f1cf8e", glow=1.5); shape = mat("#5a3a26", glow=.5)
    box((3.4, 3.6, .1), (0, 0, -.3), paint("#a98a62"), bev=0)
    for x in (-.98, .98): box((.42, 3.4, .22), (x, 0, 0), wood(DARK), bev=.02)
    box((1.56, .5, .20), (0, 1.32, 0), wood(DARK), bev=.02); box((1.56, .8, .20), (0, -1.3, 0), wood(DARK), bev=.02); box((1.6, 2.1, .02), (0, .12, -.06), glass, bev=0)
    # Duff as frosted glass shows him: broad, hair tied back, plugs in his ears.
    ball(.34, (0, .28, -.03), shape, (1, 1.22, .04), seg=28, rings=16); ball(.355, (.0, .46, -.028), shape, (1, .72, .03), seg=28, rings=14); cyl(.19, .34, (0, -.14, -.03), shape, 18)
    bend(curve([(-.26, .58, -.03), (-.42, .56, -.03), (-.52, .40, -.03), (-.50, .16, -.03), (-.44, -.02, -.03)]), [.10-.0028*k for k in range(25)], shape)
    for x in (-1, 1): ball(.065, (x*.355, .17, -.03), shape, (1, 1.2, .1), seg=14, rings=8)
    prism([(-.80, -.95), (.80, -.95), (.80, -.52), (.70, -.32), (.34, -.16), (.17, -.08), (-.17, -.08), (-.34, -.16), (-.70, -.32), (-.80, -.52)], .012, (0, 0, -.028), shape)
    for x in (-.27, .27): box((.05, 2.1, .06), (x*2.0, .12, .0), wood(DARK), bev=.01)
    box((.9, .3, .05), (0, -1.12, .13), metal(), bev=.02); quad(.8, .22, (0, -1.12, .165), img("nameplate"))
    ball(.1, (.98, -.35, .24), metal("#f0c065"), seg=16, rings=10)
ICONS = dict(start=start, battle=battle, hook=hook, rest=rest, cache=cache, event=event, stairs=stairs, mid=mid, boss=boss, light=light)
VIEW = {"stairs": (24, 26), "cache": (26, 0), "rest": (18, -14), "hook": (6, 30), "battle": (8, 0)}

def shoot(path, px, tall, tilt, turn, clear, spp):
    sc = bpy.context.scene; c = bpy.data.cameras.new("c"); o = bpy.data.objects.new("c", c); sc.collection.objects.link(o); c.type = 'ORTHO'; c.ortho_scale = tall
    a, b = math.radians(tilt), math.radians(turn); at_ = Vector((math.sin(b)*math.cos(a), math.sin(a), math.cos(b)*math.cos(a)))*6
    o.location = CONV @ at_; o.rotation_euler = (-(CONV @ at_)).to_track_quat('-Z', 'Y').to_euler(); sc.camera = o
    w = bpy.data.worlds.new("w"); w.use_nodes = True; sc.world = w; w.node_tree.nodes["Background"].inputs[0].default_value = (*lin("#c9b49a"), 1); w.node_tree.nodes["Background"].inputs[1].default_value = .55
    area((-3, 4.5, 4), (0, 0, 0), (2.4, 2.4), "#ffe2b8", 330); area((4, 1.5, -2.5), (0, 0, 0), (2, 3), "#8fd0e6", 170)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3; sc.render.film_transparent = clear
    sc.render.resolution_x = sc.render.resolution_y = px; sc.view_settings.view_transform = 'Standard'; sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA' if clear else 'RGB'
    sc.render.filepath = os.path.abspath(path); bpy.ops.render.render(write_still=True)

if __name__ == "__main__":
    from PIL import Image, ImageDraw, ImageFont
    os.makedirs("skin/icons", exist_ok=True); L.DEC = "/tmp/skin_dec"; os.makedirs(L.DEC, exist_ok=True)
    im = Image.new("RGB", (512, 140), "#e0ae58"); d = ImageDraw.Draw(im); f = ImageFont.truetype("fonts/DejaVuSerif-Bold.ttf", 104); d.text((256, 66), "DUFF", font=f, fill="#2a1710", anchor="mm"); im.save(L.DEC+"/nameplate.png")
    todo = sys.argv[1:] or [*ICONS, "duff"]
    for n in todo:
        reset()
        if n == "duff": duff(); shoot("skin/duff.png", 384, 2.62, 0, 0, False, 48)
        else: ICONS[n](); shoot(f"skin/icons/{n}.png", 192, 1.72, *VIEW.get(n, (10, -16)), True, 48)
        print("ICON", n)
