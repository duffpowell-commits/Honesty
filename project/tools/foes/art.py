"""The enemies' flat pictures (eyes, labels, papers, dials), drawn from scratch with PIL. art.py draws only what a build asks for."""
import os, sys, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
F = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "fonts"); S = 2
SER, SANS, MONO, OBL, SER2 = "DejaVuSerif-Bold", "Lato-Bold", "DejaVuSansMono-Bold", "FreeSansBoldOblique", "FreeSerifBold"
INK, PAPER, RED, GREEN, BRASS = "#231b22", "#e6dabd", "#b5281f", "#2f9a5c", "#c0913f"
def font(n, s): return ImageFont.truetype(f"{F}/{n}.ttf", int(s))
def new(w, h, c=PAPER): im = Image.new("RGB", (w*S, h*S), c); return im, ImageDraw.Draw(im)
def T(d, x, y, t, f, s, c=INK, a="mm", **k): d.text((x*S, y*S), t, font=font(f, s*S), fill=c, anchor=a, **k)
def B(*v): return tuple(x*S for x in v)
def hexc(c): return tuple(int(c[i:i+2], 16) for i in (1, 3, 5))
def mixc(a, b, t): a, b = hexc(a), hexc(b); return tuple(int(x+(y-x)*t) for x, y in zip(a, b))
def grime(im, amt=18, seed=1, c=(60, 40, 25)):
    q = random.Random(seed); w, h = im.size; n = Image.new("L", (24, 24)); n.putdata([q.randint(0, 255) for _ in range(576)]); n = n.resize((w, h), Image.BICUBIC).point(lambda v: max(0, v-120)*amt//100); return Image.composite(Image.new("RGB", im.size, c), im, n)
def iris(sclera, col, dark, pupil="round", look=(0, 0), size=.62, ring=None, w=256, h=200, tired=False):
    """An eye the way the crew's are painted: dark top edge, a ringed iris, a hard catch-light."""
    im, d = new(w, h, sclera)
    for k in range(40): d.rectangle((0, k*S, w*S, k*S+S), fill=mixc(dark, sclera, min(1, (k/40)**.7*.9+.1)))
    if tired: d.rectangle((0, h*.86*S, w*S, h*S), fill=mixc(sclera, dark, .3))
    cx, cy, r = w/2+look[0]*w, h/2+look[1]*h, h*size/2
    for k in range(24): t = k/23; rr = r*(1-t*.62); d.ellipse(B(cx-rr, cy-rr, cx+rr, cy+rr), fill=mixc(dark, col, min(1, .25+t*1.1)) if t < .65 else mixc(col, "#ffffff", (t-.65)*.5))
    d.ellipse(B(cx-r, cy-r, cx+r, cy+r), outline=dark, width=int(r*.13*S))
    if ring: d.ellipse(B(cx-r*.66, cy-r*.66, cx+r*.66, cy+r*.66), outline=ring, width=int(r*.07*S))
    p = "#120d14"
    if pupil == "round": d.ellipse(B(cx-r*.36, cy-r*.36, cx+r*.36, cy+r*.36), fill=p)
    elif pupil == "pin": d.ellipse(B(cx-r*.17, cy-r*.17, cx+r*.17, cy+r*.17), fill=p)
    elif pupil == "slit": d.polygon([(int((cx+x*r)*S), int((cy+y*r)*S)) for x, y in ((0, -.8), (.2, 0), (0, .8), (-.2, 0))], fill=p)
    elif pupil == "bar": d.rounded_rectangle(B(cx-r*.7, cy-r*.17, cx+r*.7, cy+r*.17), int(r*.15*S), fill=p)
    elif pupil == "wide": d.ellipse(B(cx-r*.62, cy-r*.62, cx+r*.62, cy+r*.62), fill=p)
    elif pupil == "spiral":
        for k in range(150): a = k*.13; q = r*.85*k/150; d.ellipse(B(cx+math.cos(a)*q-r*.055, cy+math.sin(a)*q-r*.055, cx+math.cos(a)*q+r*.055, cy+math.sin(a)*q+r*.055), fill=p)
    elif pupil == "star": d.polygon([(int((cx+math.sin(k*math.pi/5)*r*(.72 if k % 2 == 0 else .32))*S), int((cy-math.cos(k*math.pi/5)*r*(.72 if k % 2 == 0 else .32))*S)) for k in range(10)], fill=p)
    elif pupil == "dollar": T(d, cx, cy, "$", SER, r*1.4, p)
    elif pupil == "up": d.polygon([(int((cx+x*r)*S), int((cy+y*r)*S)) for x, y in ((0, -.75), (.6, 0), (.22, 0), (.22, .7), (-.22, .7), (-.22, 0), (-.6, 0))], fill=p)
    d.ellipse(B(cx-r*.55, cy-r*.62, cx-r*.15, cy-r*.22), fill="#fffdf4"); d.ellipse(B(cx+r*.28, cy+r*.3, cx+r*.45, cy+r*.47), fill="#fffdf4"); return im
A = {}
def art(f): A[f.__name__] = f; return f
def check(d, cx, cy, r, c, w): d.line([(int((cx+x*r)*S), int((cy+y*r)*S)) for x, y in ((-.62, .02), (-.18, .5), (.68, -.55))], fill=c, width=int(w*S), joint="curve"); [d.ellipse(B(cx+x*r-w/2, cy+y*r-w/2, cx+x*r+w/2, cy+y*r+w/2), fill=c) for x, y in ((-.62, .02), (-.18, .5), (.68, -.55))]
def cross(d, cx, cy, r, c, w):
    for s in (-1, 1): d.line(B(cx-r*.55*s, cy-r*.55, cx+r*.55*s, cy+r*.55), fill=c, width=int(w*S))
def chips(d, w, h, n, c, seed, edge=True, r=None):
    q = random.Random(seed)
    for _ in range(n):
        if r: a = q.uniform(0, 6.28); x, y = w/2+math.cos(a)*r*q.uniform(.86, 1.0), h/2+math.sin(a)*r*q.uniform(.86, 1.0)
        else: x, y = q.uniform(0, w), q.choice((q.uniform(0, h*.12), q.uniform(h*.88, h))) if edge else q.uniform(0, h)
        s = q.uniform(4, 15); d.polygon([(int((x+math.cos(k*1.05)*s*q.uniform(.5, 1.2))*S), int((y+math.sin(k*1.05)*s*q.uniform(.4, 1))*S)) for k in range(6)], fill=c)
# ---------------------------------------------------------------- Flaky Test
def flaky(good):
    c, k = ("#2f8f57", "#1c5a38") if good else ("#b9352a", "#6e1a17"); im, d = new(512, 512, c); d.ellipse(B(6, 6, 506, 506), outline="#e9dfc6", width=26*S); d.ellipse(B(34, 34, 478, 478), outline=k, width=6*S)
    chips(d, 512, 512, 46, "#7d7466", 3 if good else 5, r=250); chips(d, 512, 512, 12, "#d9cfb4", 8 if good else 9, r=235)
    T(d, 256, 418, "PASS" if good else "FAIL", OBL, 82, "#efe6cc"); d.line(B(150, 462, 362, 458), fill=k, width=4*S); return grime(im, 30, 2 if good else 4)
A["flaky_pass"] = lambda: flaky(True); A["flaky_fail"] = lambda: flaky(False)
A["eye_pass"] = lambda: iris("#f1ead2", "#3f7a4f", "#10301d", "round", (0, .06), .56)
A["eye_fail"] = lambda: iris("#f4e6c8", "#d8a122", "#4a0f0c", "pin", (0, 0), .6)
@art
def flaky_plate():
    im, d = new(512, 220, "#c9bfa6"); d.rectangle(B(8, 8, 504, 212), outline=INK, width=5*S); T(d, 256, 70, "RAN 7 TIMES", MONO, 50); T(d, 256, 150, "PASSED: SOMETIMES", MONO, 40, RED); return grime(im)
# ---------------------------------------------------------------- Lint Gremlin
A["eye_lint"] = lambda: iris("#f6efb8", "#e9c22e", "#3a2140", "pin", (0, .02), .74)
@art
def lint_note():
    im, d = new(256, 320, "#f0e7cd")
    for k in range(9): y = 36+k*30; d.line(B(24, y, 24+(190, 150, 205, 120, 180, 90, 200, 160, 110)[k], y), fill="#5a5460", width=6*S)
    for k in (1, 3, 4, 7): y = 36+k*30; [d.line([(int((20+x)*S), int((y+9+(5 if (x//12) % 2 else 0))*S)) for x in range(0, 200, 12)], fill=RED, width=4*S)]
    d.ellipse(B(120, 100, 236, 150), outline=RED, width=5*S); T(d, 214, 286, "-1", SER, 40, RED); return im
# ---------------------------------------------------------------- Rubberstamp
A["eye_stampv"] = lambda: iris("#efe4bd", "#c99a1e", "#2b1a10", "bar", (0, .08), .72, tired=True)
@art
def approved():
    im, d = new(640, 220, "#e6dabd"); d.rounded_rectangle(B(14, 14, 626, 206), 22*S, outline="#2b7a4b", width=14*S); d.rounded_rectangle(B(36, 36, 604, 184), 12*S, outline="#2b7a4b", width=4*S); T(d, 320, 110, "APPROVED", SER, 88, "#2b7a4b"); q = random.Random(4); [d.ellipse(B(x, y, x+s, y+s), fill="#e6dabd") for x, y, s in ((q.uniform(20, 620), q.uniform(15, 200), q.uniform(2, 7)) for _ in range(260))]; return im
@art
def approved_rev():   # the rubber itself: raised letters, inked, and backwards
    im, d = new(512, 512, "#1f4a33"); d.ellipse(B(20, 20, 492, 492), outline="#3fae6c", width=20*S); T(d, 256, 226, "APPROVED", SER, 74, "#3fae6c"); T(d, 256, 306, "UNREAD", SER, 48, "#3fae6c"); return im.transpose(Image.FLIP_LEFT_RIGHT)
@art
def form_ok():
    im, d = new(300, 400, "#efe6cd"); T(d, 150, 34, "FORM 27-B", SER, 28)
    for k in range(8): d.line(B(26, 74+k*26, (270, 240, 262, 180, 270, 210, 255, 140)[k], 74+k*26), fill="#8a8078", width=5*S)
    st = Image.new("RGBA", (260*S, 90*S), (0, 0, 0, 0)); e = ImageDraw.Draw(st); e.rounded_rectangle(B(5, 5, 255, 85), 10*S, outline="#2b7a4b", width=8*S); e.text(B(130, 45), "APPROVED", font=font(SER, 38*S), fill="#2b7a4b", anchor="mm"); st = st.rotate(14, expand=True, resample=Image.BICUBIC); im.paste(st, B(18, 250), st); return im
def draw(names, out):
    for n in names:
        p = f"{out}/{n}.png"
        A[n]().resize([x//S for x in A[n]().size], Image.LANCZOS).save(p)
class Pics(dict): pass
# ---------------------------------------------------------------- Auto-Approve, Ticket Tick, Context Leech, Backlog Brute
A["eye_auto"] = lambda: iris("#f3ecd2", "#46a86c", "#143522", "wide", (0, .05), .7)
A["eye_tick"] = lambda: iris("#f2dcae", "#d8541f", "#3a0f0a", "slit", (0, 0), .8)
A["eye_leech"] = lambda: iris("#d9ecd9", "#2f8f8a", "#0d2f36", "round", (0, 0), .74, tired=True)
A["eye_brute"] = lambda: iris("#efe2bd", "#b5642a", "#3a1a10", "pin", (0, .04), .62, tired=True)
@art
def auto_panel():
    im, d = new(512, 512, "#2c7a4e"); d.rounded_rectangle(B(18, 18, 494, 494), 26*S, outline="#d8b25a", width=8*S); d.rounded_rectangle(B(34, 34, 478, 478), 18*S, outline="#1c5a38", width=4*S); chips(d, 512, 512, 26, "#8d8672", 12); return grime(im, 34, 6)
@art
def auto_side():
    im, d = new(512, 512, "#2c7a4e"); d.rounded_rectangle(B(18, 18, 494, 494), 26*S, outline="#d8b25a", width=8*S); d.ellipse(B(110, 110, 402, 402), fill="#e6dabd"); check(d, 256, 256, 130, "#2c7a4e", 40); chips(d, 512, 512, 22, "#8d8672", 14); return grime(im, 34, 7)
@art
def auto_slip():
    im, d = new(200, 420, "#efe6cd")
    for k_ in range(5): y = 50+k_*78; check(d, 45, y, 26, "#2f9a5c", 9); d.line(B(86, y-10, 178, y-10), fill="#8a8078", width=6*S); d.line(B(86, y+10, 150, y+10), fill="#8a8078", width=6*S)
    return im
@art
def ticket_strip():
    im, d = new(1536, 128, "#5f97b8")
    for k_ in range(6):
        x = k_*256; d.rectangle(B(x+10, 10, x+246, 118), outline="#e9dfc4", width=5*S); T(d, x+128, 42, "TICKET", SER, 44, "#f0e7cd"); T(d, x+128, 90, ("#404", "OVERDUE", "#405", "WONTFIX", "#1", "ME TOO")[k_], MONO, 40, "#17303f" if k_ % 2 == 0 else "#f6d36a"); [d.ellipse(B(x-5, y, x+5, y+10), fill="#17303f") for y in range(6, 126, 17)]
    return grime(im, 24, 5)
@art
def ticket_end():
    im, d = new(512, 512, "#d9cfb2"); [d.ellipse(B(256-r, 256-r, 256+r, 256+r), outline=("#5f97b8" if (r//9) % 2 else "#efe6cd"), width=3*S) for r in range(70, 252, 9)]; d.ellipse(B(186, 186, 326, 326), fill="#8a5c36"); d.ellipse(B(206, 206, 306, 306), fill="#3a2417"); return im
@art
def ticket_one():
    im, d = new(400, 220, "#dfc08a"); d.rectangle(B(12, 12, 388, 208), outline="#8a3a22", width=6*S); T(d, 200, 66, "TICKET", SER, 54, "#8a3a22"); T(d, 200, 150, "#404", MONO, 74); return grime(im, 24, 9)
@art
def jug():
    im, d = new(1024, 512, "#7fb6b4")
    for y in range(90, 512): d.line(B(0, y, 1024, y), fill=mixc("#4fa3a2", "#1d5f68", (y-90)/422), width=S)
    d.rectangle(B(0, 86, 1024, 96), fill="#c6e8df"); q = random.Random(5); words = ["THE BRIEF", "TODO", "PLEASE READ", "RULE 1", "NOTES", "HOW TO", "RULE 2", "WHY", "SPEC", "IMPORTANT"]
    for k_, w in enumerate(words*2):
        n = Image.new("RGBA", (150*S, 190*S), (0, 0, 0, 0)); e = ImageDraw.Draw(n); e.rectangle((8*S, 8*S, 142*S, 182*S), fill=(226, 224, 196, 235)); e.text((75*S, 40*S), w, font=font(MONO, min(26, 210/len(w))*S), fill="#26323a", anchor="mm"); [e.line((24*S, y*S, (126-(y*7) % 44)*S, y*S), fill="#6f8a86", width=5*S) for y in range(72, 170, 18)]
        n = n.rotate(q.uniform(-60, 60), expand=True, resample=Image.BICUBIC); im.paste(n, (int((k_*51+q.uniform(-20, 20)-60)*S), int(q.uniform(110, 330)*S)), n)
    ov = Image.new("RGB", im.size, "#2f7f84"); im = Image.blend(im, ov, .18); d = ImageDraw.Draw(im)
    for _ in range(60): x, y, r = q.uniform(0, 1024), q.uniform(100, 500), q.uniform(3, 9); d.ellipse(B(x-r, y-r, x+r, y+r), outline="#bfe6de", width=2*S)
    for x in (110, 370, 620, 880): d.rectangle(B(x, 20, x+22, 500), fill=mixc("#4fa3a2", "#e2f6ee", .55))
    return im
@art
def jug_label():
    im, d = new(420, 180, "#e6dabd"); d.rectangle(B(8, 8, 412, 172), outline="#1d5f68", width=7*S); T(d, 210, 60, "CONTEXT", SER, 62, "#1d5f68"); T(d, 210, 126, "128k, NOW 3", MONO, 40, RED); return grime(im)
def tkface(k_):
    im, d = new(420, 300, ("#e0c58f", "#d9d0b4", "#dcb98a")[k_]); d.rectangle(B(12, 12, 408, 288), outline="#7a3420", width=6*S); T(d, 210, 262, ("#0001, 9 YEARS OLD", "DUPLICATE OF #0003", "ALREADY DONE")[k_], MONO, 27, "#7a3420"); [d.ellipse(B(x-9, y-9, x+9, y+9), fill="#5a4030") for x in (0, 420) for y in range(20, 300, 32)]; return grime(im, 26, 20+k_)
for _k in range(3): A["tkface%d" % _k] = (lambda k_: lambda: tkface(k_))(_k)
@art
def sticky():
    im, d = new(200, 200, "#d9b33c"); T(d, 100, 72, "LATER", OBL, 54); d.line(B(30, 130, 168, 126), fill="#7a5c1c", width=6*S); d.line(B(30, 158, 120, 156), fill="#7a5c1c", width=6*S); return im
@art
def bale():
    im, d = new(256, 256, "#d6c9a4")
    for y in range(6, 256, 9): d.line(B(0, y, 256, y+(y*7 % 5)-2), fill=("#a89770" if y % 2 else "#efe5c8"), width=3*S)
    return im
# ---------------------------------------------------------------- Hallucinoid, Fake Citation, Vanity Metric, Dark Pattern
A["eye_cite"] = lambda: iris("#f3ecd2", "#7a8a94", "#1d2430", "round", (.16, .05), .6)
A["eye_vain"] = lambda: iris("#f6efd8", "#2f8f94", "#12363a", "up", (.05, .1), .82, tired=True)
A["eye_dark"] = lambda: iris("#f7b3d2", "#e2337f", "#4a0b2c", "slit", (0, 0), .9)
@art
def ball8():
    im, d = new(1024, 512, "#6d5aa6"); q = random.Random(2)
    for k_ in range(520): a = k_*.19; r = 250-k_*.45; x, y = 512+math.cos(a)*r*1.9, 256+math.sin(a)*r; s = 34-k_*.04; d.ellipse(B(x-s, y-s*.6, x+s, y+s*.6), fill=mixc("#56458f", "#b9d9e6", (.5+.5*math.sin(k_*.33))*q.uniform(.6, 1)))
    im = im.filter(ImageFilter.GaussianBlur(9*S)); d = ImageDraw.Draw(im)
    e = iris("#eef4ee", "#46c3cf", "#2a1d55", "spiral", (0, 0), .84, ring="#f2d36b", w=300, h=230); m = Image.new("L", e.size, 0); n = 60; ImageDraw.Draw(m).polygon([(int((150+math.cos(2*math.pi*k_/n)*146)*S), int((115+math.copysign(abs(math.sin(2*math.pi*k_/n))**1.45, math.sin(2*math.pi*k_/n))*108)*S)) for k_ in range(n)], fill=255)
    o = Image.new("RGB", e.size, "#23163f"); im.paste(o, B(362, 138), m.resize((e.width, e.height)).filter(ImageFilter.MaxFilter(25))); im.paste(e, B(362, 138), m)
    d.ellipse(B(330, 60, 400, 100), fill="#f4fbff"); d.ellipse(B(310, 112, 330, 126), fill="#f4fbff"); return im
@art
def starcloth():
    im, d = new(1024, 512, "#5a3a92"); q = random.Random(9)
    for _ in range(46):
        x, y, r = q.uniform(0, 1024), q.uniform(30, 440), q.uniform(9, 24); d.polygon([(int((x+math.sin(k_*math.pi/4)*r*(1 if k_ % 2 == 0 else .28))*S), int((y-math.cos(k_*math.pi/4)*r*(1 if k_ % 2 == 0 else .28))*S)) for k_ in range(8)], fill="#e2b955")
    d.rectangle(B(0, 462, 1024, 512), fill="#d9a441"); d.rectangle(B(0, 452, 1024, 460), fill="#35205c"); [d.polygon([B(x, 462), B(x+16, 488), B(x+32, 462)], fill="#a3692a") for x in range(0, 1024, 32)]; return grime(im, 26, 3, (30, 14, 50))
@art
def cite_cover():
    im, d = new(512, 680, "#8f2c40"); d.rectangle(B(22, 22, 490, 658), outline="#e0b65c", width=9*S); d.rectangle(B(40, 40, 472, 640), outline="#e0b65c", width=3*S)
    T(d, 256, 96, "SOURCES", SER, 74, "#edc873"); T(d, 256, 560, "BY ME", SER, 48, "#edc873"); T(d, 256, 606, "FOREWORD: ALSO ME", MONO, 25, "#edc873"); return grime(im, 30, 8, (40, 8, 20))
@art
def cite_spine():
    im, d = new(160, 680, "#7a2436"); [d.rectangle(B(0, y, 160, y+14), fill="#e0b65c") for y in (40, 150, 520, 620)]; return grime(im)
@art
def cite_slip():
    im, d = new(300, 200, "#efe6cd"); T(d, 150, 60, "[1] SEE [2]", MONO, 38); T(d, 150, 120, "[2] SEE [1]", MONO, 38, RED); d.line(B(30, 160, 270, 158), fill="#8a8078", width=5*S); return im
def bar_art(k_):
    im, d = new(160, 800, ("#d9962f", "#e0a434", "#e6b03a", "#ecbc42", "#f1c84c", "#f5d258", "#f8dc68")[k_]); [d.line(B(0, y, (44 if (y//20) % 5 else 78), y), fill="#7a4a14", width=4*S) for y in range(10, 800, 20)]; d.rectangle(B(3, 3, 157, 797), outline="#8a5a1a", width=6*S); T(d, 112, 700, "+%d%%" % (9*3**k_ if k_ < 5 else 999), MONO, 24, "#7a4a14"); return grime(im, 20, k_)
for _k in range(7): A["bar%d" % _k] = (lambda k_: lambda: bar_art(k_))(_k)
@art
def eyespot():
    im, d = new(256, 256, "#1f6f78"); [d.ellipse(B(128-r, 128-r*.9, 128+r, 128+r*.9), fill=c) for r, c in ((118, "#2f9a94"), (92, "#e8c14a"), (68, "#174a5c"))]; d.polygon([(int((128+x*46)*S), int((128+y*46)*S)) for x, y in ((0, -1), (.9, 0), (.36, 0), (.36, 1), (-.36, 1), (-.36, 0), (-.9, 0))], fill="#f3ecd2"); return im
@art
def mirror():
    im, d = new(256, 300, "#a9cdd2"); d.polygon([B(30, 0), B(110, 0), B(20, 300), B(0, 300), B(0, 90)], fill="#d6ecec"); d.polygon([B(150, 0), B(180, 0), B(80, 300), B(50, 300)], fill="#c3e0e2"); T(d, 150, 160, "10/10", OBL, 62, "#3a6a74"); return im
@art
def yes_button():
    im, d = new(400, 260, "#e0246f"); d.rounded_rectangle(B(10, 10, 390, 250), 50*S, fill="#ee3b85", outline="#ffd3e6", width=10*S); T(d, 200, 112, "YES!", OBL, 118, "#fff6fa"); T(d, 200, 208, "FREE*", OBL, 46, "#8f1450"); return im
@art
def no_tongue():
    im, d = new(300, 500, "#a83a63"); d.line(B(150, 0, 150, 420), fill="#7d2448", width=12*S); T(d, 150, 400, "no thanks", SANS, 22, "#c96f90"); T(d, 150, 428, "(call Monday, 3-4 am)", SANS, 17, "#c96f90"); return im
@art
def darkhide():
    im, d = new(1024, 512, "#6b3f86")
    for r in range(-2, 14):
        for c in range(20): x, y = c*56+(r % 2)*28, r*42; d.polygon([B(x, y), B(x+28, y+34), B(x+56, y), B(x+56, y+10), B(x+28, y+44), B(x, y+10)], fill="#51306a" if (r+c) % 3 else "#8a569f")
    return grime(im, 30, 4, (30, 10, 40))

# ---------------------------------------------------------------- Merge Conflict, Orphan Commit, Rogue Agent, Infinite Loop
A["eye_mine"] = lambda: iris("#f4ead0", "#e07a2a", "#4a1c0c", "pin", (.06, 0), .74)
A["eye_theirs"] = lambda: iris("#eaf0ea", "#3a8fc4", "#12304a", "pin", (-.06, 0), .74)
A["eye_orphan"] = lambda: iris("#f6f0da", "#8a6a3a", "#33241a", "wide", (0, .04), .92)
A["eye_loop"] = lambda: iris("#eef4ea", "#2f7fc0", "#0f2a48", "spiral", (0, 0), .86)
@art
def conflict_tag():
    im, d = new(520, 150, "#e6dabd"); d.rectangle(B(6, 6, 514, 144), outline=INK, width=5*S); T(d, 260, 52, "=========", MONO, 54); T(d, 260, 108, "BOTH ARE RIGHT", MONO, 34, RED); return grime(im)
@art
def mine_tag(): im, d = new(300, 130, "#e6dabd"); T(d, 150, 65, "MINE", OBL, 84, "#c4551c"); return grime(im)
@art
def theirs_tag(): im, d = new(300, 130, "#e6dabd"); T(d, 150, 65, "THEIRS", OBL, 66, "#23689a"); return grime(im)
@art
def orphan_tag():
    im, d = new(260, 400, "#d9b97c"); d.ellipse(B(110, 20, 150, 60), fill="#4a3320"); T(d, 130, 110, "a1b2c3", MONO, 46); T(d, 130, 190, "PARENT:", MONO, 34, "#7a4a24"); T(d, 130, 244, "none", OBL, 60, RED); d.line(B(30, 300, 230, 296), fill="#8a6a3a", width=5*S); T(d, 130, 346, "please hold", SANS, 32, "#7a4a24"); return grime(im)
@art
def lens():
    im, d = new(400, 400, "#241a1e")
    for k_ in range(40): t = k_/39; r = 196*(1-t); d.ellipse(B(200-r, 200-r, 200+r, 200+r), fill=mixc("#3a0d10", "#ff4a30", t**.8) if t < .75 else mixc("#ff4a30", "#ffe0a0", (t-.75)*4))
    for r in (190, 150, 108): d.ellipse(B(200-r, 200-r, 200+r, 200+r), outline="#1c1216", width=7*S)
    d.ellipse(B(96, 80, 160, 132), fill="#ffd9cc"); d.ellipse(B(250, 268, 276, 292), fill="#ff9a80"); return im
@art
def rogue_case():
    im, d = new(400, 280, "#8a5a34"); d.rectangle(B(12, 12, 388, 268), outline="#5a3a20", width=6*S); d.rounded_rectangle(B(70, 90, 330, 190), 10*S, fill="#e6dabd"); T(d, 200, 122, "PERMISSIONS:", MONO, 26); T(d, 200, 162, "ALL OF THEM", MONO, 32, RED); return grime(im)
@art
def leash_tag(): im, d = new(200, 200, "#d9b04a"); T(d, 100, 78, "PROPERTY", SANS, 34, "#4a3010"); d.line(B(30, 128, 170, 124), fill=RED, width=14*S); T(d, 100, 128, "of studio", SANS, 28, "#4a3010"); return im
@art
def loop_band():
    im, d = new(1536, 128, "#3f86c0"); [T(d, 256+k_*512, 64, "while (true) {", MONO, 62, "#f0e7cd") for k_ in range(3)]; [d.rectangle(B(0, y, 1536, y+7), fill="#26567f") for y in (0, 121)]; return grime(im, 24, 6, (10, 30, 50))

@art
def cite_back():
    im, d = new(512, 680, "#8f2c40"); d.rectangle(B(22, 22, 490, 658), outline="#e0b65c", width=9*S); T(d, 256, 110, "PRAISE FOR ME", SER, 44, "#edc873"); [T(d, 256, y, t, SER2, 34, "#f0d9a4") for y, t in ((210, "\u201cRigorous.\u201d  Me"), (280, "\u201cWidely cited.\u201d  Me"), (350, "\u201cReal.\u201d  Also me"))]
    d.rectangle(B(170, 520, 342, 610), fill="#e6dabd"); q = random.Random(3); x = 180
    while x < 330: w = q.choice((3, 5, 8)); d.rectangle(B(x, 530, x+w, 598), fill=INK); x += w+q.choice((4, 6))
    return grime(im, 30, 8, (40, 8, 20))
# ---------------------------------------------------------------- False Green, Drift Hydra, Scope Creep, Rebase Wyrm
A["eye_fg"] = lambda: iris("#eaf6dc", "#1f6b40", "#0e2f1c", "round", (.1, .06), .66, tired=True)
@art
def fg_lens():
    im, d = new(600, 600, "#1f7a48")
    for k_ in range(60): t = k_/59; r = 296*(1-t); d.ellipse(B(300-r, 300-r, 300+r, 300+r), fill=mixc("#1d6e41", "#63d98c", t**1.1))
    for r in (250, 200, 150): d.ellipse(B(300-r, 300-r, 300+r, 300+r), outline="#2f9a5c", width=4*S)
    d.arc(B(330-280, 40, 560, 560), 200, 245, fill="#c9f5d2", width=16*S); q = random.Random(8)      # the red, where the paint missed
    for a0, l in ((62, 9), (128, 14), (300, 7)):
        for w in range(l): a = math.radians(a0+w*1.6); r = 286-q.uniform(0, 26); d.ellipse(B(300+math.cos(a)*r-9, 300+math.sin(a)*r-9, 300+math.cos(a)*r+9, 300+math.sin(a)*r+9), fill="#c2281d")
    return im
@art
def fg_back():
    im, d = new(600, 600, "#8f1a14")
    for k_ in range(60): t = k_/59; r = 296*(1-t); d.ellipse(B(300-r, 300-r, 300+r, 300+r), fill=mixc("#8f1a14", "#ff5a3c", t))
    T(d, 300, 268, "FAILED", OBL, 132, "#ffe9d6"); T(d, 300, 380, "47 OF 47", MONO, 58, "#ffe9d6"); d.polygon([B(0, 0), B(600, 0), B(600, 96), *[B(x, 96+(40 if (x//40) % 3 == 0 else 8)+(x*7 % 23)) for x in range(580, 0, -20)], B(0, 100)], fill="#2f9a5c"); return im
@art
def fg_body():
    im, d = new(1024, 512, "#a32a20"); q = random.Random(4); x = 0; pts = [B(0, 0), B(1024, 0)]
    for x in range(1024, -1, -16): pts.append(B(x, 150+90*abs(math.sin(x*.011))+q.choice((0, 0, 20, 70, 130))*(1 if (x//16) % 3 == 0 else .2)))
    d.polygon(pts, fill="#2f9a5c"); chips(d, 1024, 512, 40, "#5f1712", 3, False); chips(d, 1024, 170, 26, "#a32a20", 5, False); return grime(im, 34, 5)
@art
def fg_receipt():
    im, d = new(300, 420, "#efe6cd"); T(d, 150, 46, "ALL CLEAR", SER, 42, "#2b7a4b"); d.line(B(24, 78, 276, 78), fill=INK, width=4*S)
    for k_, (a, b) in enumerate((("ran", "0"), ("passed", "47"), ("time", "0.0s"))): T(d, 30, 124+k_*52, a, MONO, 32, a="lm"); T(d, 272, 124+k_*52, b, MONO, 36, RED if k_ != 1 else "#2b7a4b", "rm")
    d.ellipse(B(80, 284, 220, 404), outline="#2b7a4b", width=9*S); check(d, 150, 344, 48, "#2b7a4b", 15); return grime(im, 14)
@art
def fg_can(): im, d = new(600, 220, "#e6dabd"); [(T(d, 100+k_*200, 80, "GREEN", OBL, 58, "#2b7a4b"), T(d, 100+k_*200, 150, "one coat", SANS, 36)) for k_ in range(3)]; return grime(im)
for _n, _a in {"eye_h1": ("#f4ead0", "#e0912a", "#3a1a10", "slit"), "eye_h2": ("#e6e9e2", "#8a939c", "#22262c", "pin"), "eye_h3": ("#f7dfe2", "#d2476a", "#4a1220", "round"), "eye_h4": ("#dff0ea", "#3f9f98", "#123a3c", "spiral"), "eye_h5": ("#f6eecb", "#c9a21e", "#3f3010", "wide")}.items(): A[_n] = (lambda a: lambda: iris(a[0], a[1], a[2], a[3], (0, 0), .8))(_a)
@art
def fax_plate():
    im, d = new(700, 170, "#3a3036"); d.rectangle(B(8, 8, 692, 162), outline="#d9b04a", width=6*S); T(d, 400, 62, "3 EYED FAX", SER, 62, "#f2cf73"); T(d, 400, 124, "STUDI0S", SER, 40, "#f2cf73")
    d.polygon([B(*q) for q in ((40, 40), (70, 70), (100, 70), (130, 40), (124, 104), (85, 138), (46, 104))], fill="#d9702a"); [d.ellipse(B(x-8, 84, x+8, 100), fill="#f6eecb") for x in (64, 85, 106)]; d.ellipse(B(78, 112, 92, 126), fill="#f6eecb"); return im
@art
def fax_panel():
    im, d = new(700, 220, "#cfc6ae"); d.rounded_rectangle(B(20, 20, 300, 130), 8*S, fill="#25402f"); T(d, 160, 56, "COPY OF COPY", MONO, 30, "#7fe0a0"); T(d, 160, 100, "OF COPY OF", MONO, 30, "#7fe0a0")
    for r in range(3):
        for c in range(4): d.rounded_rectangle(B(330+c*56, 24+r*58, 374+c*56, 68+r*58), 6*S, fill=("#8f8776", "#c0913f", "#b5281f", "#5f97b8")[(r*4+c*3) % 4 if (r+c) % 3 == 0 else 0])
    d.rounded_rectangle(B(570, 40, 670, 170), 14*S, fill="#2f9a5c"); T(d, 620, 105, "x5", OBL, 54, PAPER); T(d, 160, 176, "TONER: LOW  TRUTH: LOW", MONO, 20); return grime(im, 24)
@art
def fax_out():
    im, d = new(300, 460, "#efe6cd")
    for k_ in range(3):
        y = 90+k_*140; w = 60+k_*16; d.polygon([B(*q) for q in ((150-w, y-44), (150-w*.4, y-14+k_*9), (150+w*.4, y-14), (150+w, y-44-k_*8), (150+w*.7, y+30), (150+k_*12, y+56), (150-w*.7, y+30))], fill=("#c9682c", "#a98a70", "#8f8a80")[k_]); [d.ellipse(B(150-30+q*30-7, y+4+k_*q*5, 150-30+q*30+7, y+18+k_*q*5), fill="#efe6cd") for q in range(3+k_)]
    return im
@art
def creep_eye():
    im = iris("#f3ecd2", "#c9861e", "#3a2212", "round", (0, .02), .9, w=300, h=240); return im
def drawer(t):
    im, d = new(420, 220, "#c8d0b8"); d.rectangle(B(8, 8, 412, 212), outline="#6f8a76", width=7*S); d.rectangle(B(120, 34, 300, 92), fill="#f0e7cd", outline="#8a6426", width=6*S); T(d, 210, 63, t, MONO, min(34, 290/len(t))); return grime(im, 26, len(t))
for _k, _t in enumerate(("V1", "V1.1", "V2?", "ALSO", "NICE TO HAVE", "PHASE 9")): A["drawer%d" % _k] = (lambda t: lambda: drawer(t))(_t)
@art
def also_list():
    im, d = new(300, 1100, "#efe6cd"); T(d, 150, 50, "AND ALSO", SER, 44, RED)
    for k_, t in enumerate(("multiplayer", "a pet", "weather", "fishing", "crafting", "a sequel", "crypto?", "a boat", "seasons", "romance", "fishing 2", "golf", "voice", "lore", "a hat")): y = 120+k_*64; d.rectangle(B(24, y-14, 52, y+14), outline=INK, width=4*S); T(d, 72, y, t, SANS, 38, a="lm")
    return im
@art
def plus_one(): im, d = new(200, 200, "#e3bd3f"); T(d, 100, 100, "+1", OBL, 120, "#7a4a14"); return im
@art
def one_more(): im, d = new(460, 260, "#e6dabd"); d.rectangle(B(8, 8, 452, 252), outline="#8a5c36", width=9*S); T(d, 230, 90, "ONE MORE", OBL, 74, RED); T(d, 230, 176, "THING", OBL, 74, RED); return grime(im)
A["eye_wyrm"] = lambda: iris("#f6e6b0", "#e59a1f", "#3f1208", "slit", (0, 0), .94)
def spine_(n, c):
    im, d = new(220, 300, c); [d.rectangle(B(0, y, 220, y+12), fill="#e0b65c") for y in (22, 266)]; d.rounded_rectangle(B(36, 78, 184, 222), 10*S, fill="#e6dabd", outline="#e0b65c", width=6*S); T(d, 110, 150, n, SER, 92); return grime(im, 28, len(n)+3, (20, 8, 20))
for _k, _n in enumerate(("7", "2", "11", "4", "1", "9", "3", "12", "5", "8", "2", "10", "6", "1", "13", "?")): A["vol%d" % _k] = (lambda n, c: lambda: spine_(n, c))(_n, ("#8d55c4", "#b03a60", "#7a5cc4", "#3a93a0")[_k % 4])
@art
def wyrm_tag(): im, d = new(320, 190, "#e6dabd"); T(d, 160, 56, "HISTORY", SER, 48); d.line(B(30, 56, 290, 54), fill=RED, width=8*S); T(d, 160, 128, "tidied up", OBL, 50, RED); return grime(im)
# ---------------------------------------------------------------- the rival crew
def lampface(kind):
    im, d = new(360, 360, "#1c6b40")
    for k_ in range(50): t = k_/49; r = 178*(1-t); d.ellipse(B(180-r, 180-r, 180+r, 180+r), fill=mixc("#1f7a48", "#8df0a8", t**1.2))
    if kind == 0:
        for s in (-1, 1): d.ellipse(B(180+s*72-46, 128, 180+s*72+46, 232), fill="#f2f8e6", outline="#0f3a22", width=9*S); d.ellipse(B(180+s*72-20, 160, 180+s*72+24, 212), fill="#0f3a22"); d.ellipse(B(180+s*72-10, 166, 180+s*72+4, 182), fill="#ffffff"); d.line([B(180+s*122, 104), B(180+s*72, 92), B(180+s*30, 112)], fill="#0f3a22", width=15*S, joint="curve")
    elif kind == 1: check(d, 180, 184, 120, "#f2f8e6", 40)
    else: d.chord(B(74, 60, 286, 290), 8, 172, fill="#0f3a22"); d.chord(B(90, 76, 270, 262), 8, 172, fill="#f2f8e6"); [d.line(B(180+x*38, 180, 180+x*34, 262), fill="#0f3a22", width=5*S) for x in (-2, -1, 0, 1, 2)]
    return im
for _k in range(3): A["lampface%d" % _k] = (lambda k_: lambda: lampface(k_))(_k)
@art
def gl_back(): im, d = new(300, 640, "#26282e"); T(d, 150, 120, "NOT", OBL, 74, "#8fe3a8"); T(d, 150, 200, "WIRED", OBL, 74, "#8fe3a8"); T(d, 150, 280, "TO", OBL, 74, "#8fe3a8"); T(d, 150, 360, "ANYTHING", OBL, 50, "#8fe3a8"); return grime(im)
A["eye_conf"] = lambda: iris("#f6efdc", "#8a4fd0", "#2a1246", "star", (0, .05), .84, tired=True)
@art
def gauge():
    im, d = new(700, 700, "#efe6cd"); d.ellipse(B(6, 6, 694, 694), fill="#efe6cd", outline="#6a4a1c", width=10*S)
    for a0, a1, c in ((150, 215, "#b5281f"), (215, 290, "#d9a441"), (290, 390, "#2f9a5c")): d.arc(B(50, 50, 650, 650), a0, a1, fill=c, width=46*S)
    for k_ in range(25): a = math.radians(150+k_*10); r0 = 300; r1 = 236 if k_ % 6 == 0 else 262; d.line(B(350+math.cos(a)*r0, 350+math.sin(a)*r0, 350+math.cos(a)*r1, 350+math.sin(a)*r1), fill=INK, width=(9 if k_ % 6 == 0 else 5)*S)
    T(d, 350, 122, "SURE", SER, 50); T(d, 598, 520, "100%", SER, 50, "#1f6b40"); return im
@art
def gauge_back(): im, d = new(500, 500, "#8a5f22"); d.ellipse(B(20, 20, 480, 480), outline="#c0913f", width=14*S); T(d, 250, 200, "LAST", SANS, 52, "#f0dca4"); T(d, 250, 262, "CALIBRATED", SANS, 52, "#f0dca4"); T(d, 250, 340, "NEVER", OBL, 84, "#ffd9b0"); return grime(im)
@art
def grin(): im, d = new(420, 160, "#4a1626"); d.rectangle(B(0, 24, 420, 126), fill="#f6f0de"); [d.line(B(x, 18, x, 134), fill="#a89c88", width=5*S) for x in range(30, 420, 45)]; d.line(B(0, 76, 420, 76), fill="#a89c88", width=5*S); d.rectangle(B(256, 26, 298, 74), fill="#e2b23c"); return im
@art
def velvet():
    im, d = new(512, 512, "#7446b0"); [d.polygon([B(x, y-26), B(x+18, y), B(x, y+26), B(x-18, y)], outline="#8f63c8", fill="#6a3da6") for x in range(0, 540, 48) for y in range((x//48 % 2)*32, 560, 64)]; return grime(im, 24, 2, (30, 10, 50))
A["eye_cn"] = lambda: iris("#f4e9cc", "#d23a2a", "#3f0f0c", "round", (0, .02), .82, ring="#f0b04a")
@art
def pagefeather():
    im, d = new(160, 220, "#eadfc2"); [d.line(B(18, 26+k_*22, 142-(k_*37 % 50), 26+k_*22), fill="#8a8078", width=5*S) for k_ in range(7)]; T(d, 122, 196, "[1]", MONO, 30, RED); return grime(im, 26, 3)
@art
def cn_beard():
    im, d = new(260, 900, "#efe6cd")
    for k_ in range(13): y = 50+k_*64; T(d, 20, y, "[%d]" % (k_+1), MONO, 34, RED, "lm"); T(d, 96, y, "ibid." if k_ else "me", SER2, 40, INK, "lm")
    return im
@art
def cn_sash(): im, d = new(900, 130, "#a8281f"); T(d, 450, 65, "[ CITATION NEEDED ]", MONO, 66, "#f3e6c4"); return grime(im)
A["eye_met"] = lambda: iris("#fbf4da", "#c98a14", "#3a2408", "dollar", (0, 0), .92)
@art
def counter():
    im, d = new(720, 300, "#2a2320")
    for k_, c in enumerate("+900%"): x = 20+k_*138; d.rounded_rectangle(B(x, 30, x+128, 270), 12*S, fill="#f1e7c8"); T(d, x+64, 150, c, SER, 150 if c != "%" else 110, "#7a2a14" if c in "+%" else INK); d.line(B(x, 150, x+128, 150), fill="#2a2320", width=6*S)
    return im
@art
def counter_back(): im, d = new(720, 300, "#3a302a"); T(d, 360, 110, "OF WHAT?", OBL, 92, "#e3b93f"); T(d, 360, 210, "axis not shown", SANS, 48, "#c9bfa4"); return grime(im)
@art
def pinstripe():
    im, d = new(512, 512, "#d9a031"); [d.rectangle(B(x, 0, x+7, 512), fill="#7a4a14") for x in range(18, 512, 42)]; return grime(im, 26, 3)
@art
def tapes(): im, d = new(900, 120, "#f2cf4a"); [d.line(B(x, 0, x, 58 if (x//18) % 5 == 0 else 32), fill=INK, width=4*S) for x in range(9, 900, 18)]; [T(d, 9+k_*90+45, 86, str(k_*100), MONO, 34) for k_ in range(10)]; return im
@art
def report(): im, d = new(420, 300, "#efe6cd"); d.line([B(40, 250), B(140, 210), B(220, 190), B(300, 90), B(390, 24)], fill="#c22f26", width=14*S, joint="curve"); d.line(B(30, 20, 30, 270), fill=INK, width=6*S); d.line(B(30, 270, 400, 270), fill=INK, width=6*S); T(d, 160, 60, "THE LINE", OBL, 50); return im
A["eye_max"] = lambda: iris("#ffd98a", "#ff7a2a", "#4a1608", "pin", (0, 0), .8)
@art
def badge(): im, d = new(300, 300, "#d1281c"); T(d, 150, 150, "999+", OBL, 118, "#fff4e4"); return im
@art
def sliders():
    im, d = new(520, 360, "#3a2a24"); d.rectangle(B(6, 6, 514, 354), outline="#c0913f", width=9*S)
    for k_, t in enumerate(("FUN", "TIME", "BUZZ", "PING")): x = 86+k_*116; d.rounded_rectangle(B(x-9, 74, x+9, 290), 8*S, fill="#17100e"); d.rounded_rectangle(B(x-34, 66 if k_ else 262, x+34, 98 if k_ else 294), 8*S, fill="#ff8a3a" if k_ else "#8d8676"); T(d, x, 326, t, SANS, 30, "#f0e2c0"); T(d, x, 40, "MAX" if k_ else "0", SANS, 28, "#ffd07a")
    return im
@art
def maxstrip(): im, d = new(120, 300, "#b85a22"); d.rectangle(B(8, 8, 112, 292), outline="#e0a04a", width=6*S); T(d, 60, 246, "MAX", SANS, 40, "#ffe2a4"); return grime(im)
A["eye_push"] = lambda: iris("#fff3e2", "#e23a2a", "#4a0c0c", "pin", (0, 0), .66)
@art
def pushplate(): im, d = new(420, 560, "#c0913f"); d.rounded_rectangle(B(18, 18, 402, 542), 24*S, outline="#7a5420", width=12*S); T(d, 210, 220, "PUSH", SER, 128, "#5a3a12"); T(d, 210, 330, "--force", MONO, 72, "#8f1a14"); [d.ellipse(B(x-16, y-16, x+16, y+16), fill="#7a5420") for x in (56, 364) for y in (56, 504)]; return grime(im, 30, 3)
@art
def hazard(): im, d = new(600, 120, "#e3b92e"); [d.polygon([B(x, 0), B(x+50, 0), B(x+10, 120), B(x-40, 120)], fill=INK) for x in range(0, 700, 100)]; return grime(im, 30, 4)
@art
def redcoat(): im, d = new(512, 512, "#b8322c"); [d.line(B(0, y, 512, y), fill="#8f211e", width=5*S) for y in range(40, 512, 74)]; d.rectangle(B(236, 0, 276, 512), fill="#e6dabd"); return grime(im, 30, 5, (40, 6, 6))
@art
def lostlog():
    im, d = new(420, 520, "#e6dabd"); [T(d, 24, 50+k_*64, t, MONO, 34, a="lm") for k_, t in enumerate(("a1 fix jump", "b7 add moon", "c3 for Duff", "d9 it's fun!", "e2 revert", "f5 sorry", "07 again"))]
    for k_ in range(7): d.line(B(16, 50+k_*64, 400-(k_*31 % 60), 46+k_*64), fill=RED, width=10*S)
    return grime(im)
A["eye_sq"] = lambda: iris("#f3e3a8", "#a8559a", "#351030", "bar", (0, 0), .82, tired=True)
def sqface(k_):
    im, d = new(420, 90, ("#e6dabd", "#d9c9a0", "#c8d8d6", "#e8cdb8")[k_]); x0 = 90+k_*60
    for s in (-1, 1): d.ellipse(B(x0+100+s*60-26, 28, x0+100+s*60+26, 60), fill="#fffdf4", outline=INK, width=5*S); d.ellipse(B(x0+100+s*60-8, 38, x0+100+s*60+8, 54), fill=INK)
    d.arc(B(x0+70, 58, x0+130, 92), 200, 340, fill=INK, width=6*S); return grime(im, 20, k_)
for _k in range(4): A["sqface%d" % _k] = (lambda k_: lambda: sqface(k_))(_k)
@art
def sq_plate(): im, d = new(600, 130, "#e0b65c"); d.rectangle(B(8, 8, 592, 122), outline="#7a5420", width=6*S); T(d, 300, 65, "ONE TIDY LINE", SER, 58, "#4a2a12"); return grime(im)
@art
def horizon():
    im, d = new(1024, 512, "#3f93c8")
    for y in range(256): d.line(B(0, y, 1024, y), fill=mixc("#9fe3ee", "#2f7fb8", y/256), width=S)
    d.rectangle(B(0, 256, 1024, 512), fill="#8a5a34"); d.rectangle(B(0, 250, 1024, 262), fill="#f6f2e2")
    for c in (0, 512, 1024):
        for k_, w in ((1, 34), (2, 60), (3, 34)): [d.line(B(c-w, 256+s*k_*34, c+w, 256+s*k_*34), fill="#f6f2e2", width=6*S) for s in (-1, 1)]
    return im
@art
def checklist(): im, d = new(360, 480, "#efe6cd"); T(d, 180, 60, "CHECKLIST", SER, 46); T(d, 180, 240, "none", OBL, 90, "#2f7fb8"); T(d, 180, 330, "required", OBL, 60, "#2f7fb8"); return grime(im, 14)
@art
def capbadge(): im, d = new(260, 160, "#1f3450"); d.ellipse(B(88, 38, 172, 122), outline="#f2cf73", width=12*S); [d.polygon([B(130+s*46, 80), B(130+s*120, 52), B(130+s*100, 96)], fill="#f2cf73") for s in (-1, 1)]; return im
@art
def belt(): im, d = new(1536, 128, "#1f3450"); [(d.polygon([B(x, 20), B(x+44, 64), B(x, 108), B(x+26, 108), B(x+72, 64), B(x+26, 20)], fill="#6ff0ff")) for x in range(20, 1536, 128)]; return im
@art
def loop_robe():
    im, d = new(1024, 512, "#40597f"); [d.ellipse(B(x-26, y-14, x+26, y+14), outline="#5f7fa8", width=5*S) for x in range(0, 1060, 88) for y in range((x//88 % 2)*34+20, 470, 68)]; d.rectangle(B(0, 470, 1024, 512), fill="#c9d6dc"); d.rectangle(B(0, 460, 1024, 470), fill="#22344f"); return grime(im, 28, 4, (10, 16, 34))
@art
def skipped(): im, d = new(320, 200, "#e6dabd"); d.rectangle(B(7, 7, 313, 193), outline=INK, width=5*S); T(d, 160, 62, "REVIEW", MONO, 50); T(d, 160, 134, "SKIPPED", OBL, 62, RED); return grime(im, 14)
@art
def done_stamp(): im, d = new(256, 256, "#7c1d18"); T(d, 128, 128, "DONE", SER, 76, "#e06a55"); return im.transpose(Image.FLIP_LEFT_RIGHT)
