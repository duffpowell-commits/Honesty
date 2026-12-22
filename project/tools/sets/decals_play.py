"""The flat pictures on the prologue's own movable props (play.py), drawn from scratch with PIL.
   python decals_play.py <out dir> <fonts dir>"""
import sys, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT, F = sys.argv[1], sys.argv[2]
SER, SANS, MONO, OBL = "DejaVuSerif-Bold", "Lato-Bold", "DejaVuSansMono-Bold", "FreeSansBoldOblique"
CREAM, INK, RED, BLUE = "#ecdfc0", "#2a2230", "#b5281f", "#2d5a78"
q = random.Random(4)
def font(n, s): return ImageFont.truetype(f"{F}/{n}.ttf", s)
def paper(w, h, c=CREAM, seed=1, fold=True):
    """Old paper: mottled, darker at the edges, folded once."""
    im = Image.new("RGB", (w, h), c); r = random.Random(seed); n = Image.new("L", (w//24+2, h//24+2)); n.putdata([r.randint(90, 165) for _ in range(n.width*n.height)]); n = n.resize((w, h), Image.BICUBIC)
    im = Image.composite(Image.new("RGB", (w, h), "#d8c496"), im, n.point(lambda v: max(0, v-120)*3)); e = Image.new("L", (w, h), 120); ImageDraw.Draw(e).rectangle((w*.05, h*.06, w*.95, h*.94), fill=0); im = Image.composite(Image.new("RGB", (w, h), "#9c7d50"), im, e.filter(ImageFilter.GaussianBlur(w*.035)))
    d = ImageDraw.Draw(im)
    if fold: d.line((w*.5, 0, w*.505, h), fill="#cdb98c", width=5); d.line((w*.507, 0, w*.512, h), fill="#fbf2d8", width=4)
    return im, d
def mid(d, xy, t, f, c, a="mm", **k): d.text(xy, t, font=f, fill=c, anchor=a, **k)
def save(im, n): im.save(f"{OUT}/{n}.png")
def wob(d, pts, c, w): d.line([(x+q.uniform(-2, 2), y+q.uniform(-2, 2)) for x, y in pts], fill=c, width=w, joint="curve")
# Vig's plan, in ink: what the marks mean
im, d = paper(720, 520, seed=3); mid(d, (360, 66), "THE PLAN", font(SER, 74), INK); wob(d, [(170, 116), (360, 110), (556, 118)], RED, 9)
for y, c, t in ((228, "#d9777a", "RAW"), (390, "#8a4a28", "COOKED")):
    d.ellipse((56, y-66, 250, y+66), fill=c, outline=INK, width=9); mid(d, (296, y), "=", font(SANS, 80), INK); mid(d, (338, y), t, font(OBL, 80), INK, "lm")
d.line([(96, 250), (150, 206), (206, 196)], fill="#fffaf0", width=17, joint="curve"); d.ellipse((84, 256, 104, 276), fill="#fffaf0")
for k in (-1, 0, 1): d.line((128+k*46, 432, 178+k*46, 348), fill=INK, width=15)
save(im, "plan")
# drawer labels, typed by somebody tired
for n, t, c in (("later", "LATER", INK), ("no", "NO", RED), ("misc", "MISC. ???", INK)): im, d = paper(420, 150, seed=len(t), fold=False); mid(d, (210, 78), t, font(MONO, 92 if len(t) < 6 else 66), c); save(im, "lab_"+n)
im, d = paper(300, 300, "#f0d65f", 8, False); mid(d, (150, 84), "FIXED IT", font(OBL, 60), INK); mid(d, (150, 156), "ONE LINE!", font(OBL, 48), INK); mid(d, (170, 234), "- Claude", font(OBL, 44), "#a5482c"); save(im, "note_fixed")
im, d = paper(300, 300, "#f2a8a4", 9, False); mid(d, (150, 100), "DID YOU", font(MONO, 48), INK); mid(d, (150, 160), "CHECK IT", font(MONO, 48), INK); mid(d, (150, 226), "?", font(MONO, 80), RED); save(im, "note_check")
im = Image.new("RGB", (360, 120), "#0f1d18"); d = ImageDraw.Draw(im); mid(d, (180, 62), "PEACE?", font(MONO, 74), "#8ff0b8"); save(im, "lcd")
# the last sheet out of the printer, holes and all
im, d = paper(520, 640, "#efe6cf", 12, False)
for x in (24, 496):
    for y in range(24, 640, 48): d.ellipse((x-9, y-9, x+9, y+9), fill="#6b5a42")
for k in range(0, 640, 96): d.rectangle((48, k, 472, k+48), fill="#d9e6cf")
mid(d, (260, 160), "WE COME", font(MONO, 72), INK); mid(d, (260, 260), "IN PEACE", font(MONO, 72), INK); mid(d, (260, 372), "(PROBABLY)", font(MONO, 50), RED); save(im, "peace")
# diner paper under the patties
im = Image.new("RGB", (900, 720), "#f1e6cf"); d = ImageDraw.Draw(im, "RGBA")
for x in range(0, 900, 60): d.rectangle((x, 0, x+29, 720), fill=(196, 56, 44, 105))
for y in range(0, 720, 60): d.rectangle((0, y, 900, y+29), fill=(196, 56, 44, 105))
g = Image.new("RGBA", im.size, (0, 0, 0, 0)); e = ImageDraw.Draw(g)
for x, y, r in ((250, 330, 150), (650, 330, 150), (470, 560, 60), (120, 600, 40), (800, 120, 34)): e.ellipse((x-r, y-r*.92, x+r, y+r*.92), fill=(150, 104, 40, 62)); e.ellipse((x-r*.8, y-r*.7, x+r*.8, y+r*.7), fill=(150, 104, 40, 40))
im = Image.alpha_composite(im.convert("RGBA"), g.filter(ImageFilter.GaussianBlur(9))).convert("RGB"); save(im, "gingham")
# place cards: a ruled frame, a coffee ring, room for the words
for n, s in (("card0", 21), ("card1", 34)):
    im, d = paper(720, 320, seed=s, fold=False); d.rounded_rectangle((20, 20, 700, 300), 14, outline="#8a5c36", width=6); d.rounded_rectangle((34, 34, 686, 286), 10, outline="#b98d5c", width=3)
    x, y = (610, 236) if s == 21 else (96, 90); [d.arc((x-54, y-54, x+54, y+54), a, a+q.randint(60, 110), fill="#c39a63", width=6) for a in (0, 130, 250)]; save(im, n)
# the build board's slate: rubbed chalk
im = Image.new("RGB", (1500, 1140), "#2a3038"); d = ImageDraw.Draw(im, "RGBA")
for k in range(170): x, y, L_, a = q.uniform(-100, 1500), q.uniform(180, 1140), q.uniform(90, 420), q.uniform(-.35, .1); d.line((x, y, x+math.cos(a)*L_, y+math.sin(a)*L_), fill=(214, 220, 214, q.randint(4, 13)), width=q.randint(18, 60))
im = im.filter(ImageFilter.GaussianBlur(5)); d = ImageDraw.Draw(im, "RGBA"); d.rectangle((0, 0, 1500, 176), fill=(20, 23, 30, 255))
for k in range(5): y = 182+k*234; d.line([(40+t*60, y+math.sin(t*1.7+k)*3) for t in range(25)], fill=(214, 220, 214, 105), width=5)
save(im, "slate")
# a ticket the Creep holds out
im, d = paper(1040, 500, seed=41, fold=False); d.rectangle((0, 0, 150, 500), fill="#d9a441"); [d.ellipse((x-13, y-13, x+13, y+13), fill="#6b4a2a") for x in (150,) for y in range(20, 500, 46)]; d.rectangle((178, 24, 1012, 476), outline="#8a5c36", width=5); save(im, "ticket")
# papers for the floor
for k in range(3):
    im, d = paper(330, 430, ["#ecdfc0", "#e6d3a6", "#efe6d2"][k], 50+k); [d.line((40, 90+j*34, 290-q.randint(0, 120), 90+j*34), fill="#8f8068", width=7) for j in range(8)]
    s = Image.new("RGBA", (300, 120), (0, 0, 0, 0)); e = ImageDraw.Draw(s); e.rounded_rectangle((8, 8, 292, 112), 14, outline=RED, width=10); e.text((150, 60), ["AGAIN", "LATER", "NOPE"][k], font=font(OBL, 66), fill=RED, anchor="mm"); s = s.rotate([14, -11, 8][k], expand=True, resample=Image.BICUBIC); im.paste(s, (165-s.width//2, 250), s)
    mid(d, (165, 46), ["TICKET", "TO DO", "REDO"][k], font(MONO, 44), INK); save(im, f"floor{k}")
for k, (c, t) in enumerate((("#f0d65f", "TEST?"), ("#f2a8a4", "ASK VIG"), ("#a9d3dc", "LUNCH"))): im, d = paper(240, 240, c, 60+k, False); mid(d, (120, 120), t, font(OBL, 62 if len(t) < 6 else 48), INK); save(im, f"sticky{k}")
im, d = paper(420, 240, seed=70, fold=False); mid(d, (210, 122), "IN", font(MONO, 170), INK); save(im, "in_card")
