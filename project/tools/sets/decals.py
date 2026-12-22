"""Every flat picture on the set (papers, screens, signs), drawn from scratch with PIL."""
import sys, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = sys.argv[1]; F = sys.argv[2]
def font(n, s): return ImageFont.truetype(f"{F}/{n}.ttf", s)
SER, SANS, MONO, OBL = "DejaVuSerif-Bold", "Lato-Bold", "DejaVuSansMono-Bold", "FreeSansBoldOblique"
CREAM, INK, RED, ORG = "#e9dcbc", "#2a2230", "#b5281f", "#d9702a"
def new(w, h, c=CREAM):
    im = Image.new("RGB", (w, h), c); return im, ImageDraw.Draw(im)
def mid(d, xy, t, f, c, a="mm", **k): d.text(xy, t, font=f, fill=c, anchor=a, **k)
def save(im, n): im.save(f"{OUT}/{n}.png")
rnd = random.Random(7)
def splat(d, x, y, r, c, seed=0):
    q = random.Random(seed); pts = []
    n = 22
    for k in range(n):
        a = 2*math.pi*k/n; rr = r*(1.0 if k % 2 else q.uniform(.55, .8)) * q.uniform(.85, 1.15)
        pts.append((x+math.cos(a)*rr, y+math.sin(a)*rr))
    d.polygon(pts, fill=c)
    for k in range(9):
        a = q.uniform(0, 6.28); rr = r*q.uniform(1.15, 1.7); s = r*q.uniform(.05, .16)
        d.ellipse((x+math.cos(a)*rr-s, y+math.sin(a)*rr-s, x+math.cos(a)*rr+s, y+math.sin(a)*rr+s), fill=c)
def smile(d, x, y, r, c):   # the grin on Blitzo's stamp
    for s in (-1, 1): d.ellipse((x+s*r*.32-r*.09, y-r*.3, x+s*r*.32+r*.09, y-r*.08), fill=c)
    d.chord((x-r*.42, y-r*.3, x+r*.42, y+r*.42), 15, 165, fill=c)
# ---- Vig: the schedule. Every bar has been moved right, twice, in pencil. The ship flag has not.
im, d = new(1400, 420, "#efe3c6")
d.rectangle((0, 0, 1400, 62), fill="#3b2a22"); mid(d, (30, 31), "THE SCHEDULE", font(SER, 40), "#e9c98a", "lm")
for k in range(14):
    x = 40 + k*96; d.line((x, 62, x, 420), fill="#cbbb97", width=3); mid(d, (x+48, 84), str(k+1), font(MONO, 26), "#8a7758")
rows = [(1, 3), (2, 4), (4, 3), (5, 4), (7, 3), (8, 4)]; cols = ["#d9702a", "#b5281f", "#59686b", "#a9582f", "#b8944a", "#d9702a"]
for k, (a, l) in enumerate(rows):
    y = 112 + k*48; x = 40 + a*96
    for g in (2, 1): d.rectangle((x-96*g*.8, y, x-96*g*.8+l*96, y+34), outline="#b8a984", width=3)
    d.rectangle((x, y, x+l*96, y+34), fill=cols[k]); d.line((x-60, y+17, x-12, y+17), fill=INK, width=5); d.polygon([(x-14, y+7), (x+2, y+17), (x-14, y+27)], fill=INK)
d.line((1290, 66, 1290, 420), fill=RED, width=12); d.rectangle((1180, 170, 1396, 262), fill=RED); mid(d, (1288, 216), "SHIP", font(OBL, 72), CREAM)
save(im, "schedule")
im, d = new(512, 200, "#b98f45"); d.rectangle((8, 8, 503, 191), outline="#6a4a1c", width=8); mid(d, (256, 72), "DON'T", font(SER, 78), "#2c1c0c"); mid(d, (256, 144), "TOUCH IT", font(SER, 62), "#2c1c0c"); save(im, "dont_touch")
im, d = new(512, 512, "#4f3322"); d.ellipse((10, 10, 502, 502), fill="#efe6cc")   # clock face: five to the deadline, and the deadline is painted red
d.ellipse((10, 10, 502, 502), outline="#8a6426", width=16)
d.pieslice((40, 40, 472, 472), -120, -90, fill="#d9886a")
for k in range(12):
    a = math.radians(k*30-90); r1, r2 = 205, 170 if k % 3 == 0 else 188
    d.line((256+math.cos(a)*r1, 256+math.sin(a)*r1, 256+math.cos(a)*r2, 256+math.sin(a)*r2), fill=INK, width=12 if k % 3 == 0 else 7)
mid(d, (256, 118), "SHIP", font(OBL, 50), RED)
a = math.radians(-120); d.line((256, 256, 256+math.cos(a)*165, 256+math.sin(a)*165), fill=INK, width=12)
a = math.radians(-92.5); d.line((256, 256, 256+math.cos(a)*112, 256+math.sin(a)*112), fill=INK, width=18); d.ellipse((238, 238, 274, 274), fill="#8a6426"); save(im, "clock")
# ---- Blitzo
for n, (word, ang, sd) in enumerate([("SMASHED", 9, 3), ("AGAIN", -12, 5), ("NOPE", 7, 8), ("BUG", -6, 11), ("", 0, 14)]):
    im, d = new(300, 380, ["#e9dcbc", "#e4d2a8", "#efe6d2", "#e2d6bd", "#e9dcbc"][n])
    for k in range(9): d.line((34, 48+k*36, 266-rnd.randint(0, 90), 48+k*36), fill="#b9ab8c", width=7)
    if word:
        s = Image.new("RGBA", (440, 160), (0, 0, 0, 0)); e = ImageDraw.Draw(s); f = font(OBL, 92 if len(word) < 6 else 74)
        e.rounded_rectangle((14, 14, 426, 146), 18, outline=RED, width=12); e.text((220, 82), word, font=f, fill=RED, anchor="mm")
        s = s.rotate(ang, expand=True, resample=Image.BICUBIC); s = s.resize((int(s.width*.68), int(s.height*.68))); im.paste(s, ((300-s.width)//2, 150), s)
    else:
        splat(d, 150, 200, 96, RED, sd); smile(d, 150, 200, 96, "#e9dcbc")
    save(im, f"stamped{n}")
im, d = new(512, 512, "#7c1d18"); splat(d, 256, 256, 170, "#e2c9a0", 21); smile(d, 256, 256, 170, "#7c1d18"); save(im, "stampface")
im = Image.new("RGBA", (256, 256), (181, 40, 31, 0)); d = ImageDraw.Draw(im); splat(d, 128, 128, 72, (176, 38, 30, 255), 33); smile(d, 128, 128, 72, (0, 0, 0, 0)); im.save(f"{OUT}/splat.png")
# ---- Torque
im, d = new(300, 380, "#f3ecd8"); mid(d, (150, 44), "TEST RUN", font(MONO, 40), INK); mid(d, (150, 100), "ALL PASSED", font(MONO, 34), "#3a7a54"); d.line((20, 134, 280, 134), fill=INK, width=4)
mid(d, (150, 176), "TIME", font(MONO, 36), INK); mid(d, (150, 250), "0.0 s", font(MONO, 78), INK); d.ellipse((8, 196, 292, 306), outline=RED, width=11); mid(d, (150, 344), "HOW?", font(OBL, 48), RED); save(im, "receipt")
im, d = new(300, 260, "#ded6c4"); d.rectangle((14, 14, 286, 206), fill="#39424a"); d.ellipse((90, 70, 210, 160), fill="#c9a06a")
for s in (-1, 1):
    for k in range(3): d.line((150+s*50, 100+k*22, 150+s*104, 78+k*42), fill="#c9a06a", width=9)
mid(d, (150, 232), "TICK", font(MONO, 34), INK); save(im, "photo_tick")
im, d = new(300, 260, "#ded6c4"); d.rectangle((14, 14, 286, 206), fill="#28362f"); d.ellipse((85, 45, 215, 175), fill="#3fae6c"); d.arc((112, 80, 188, 150), 20, 160, fill="#1c2a20", width=9); mid(d, (150, 232), "GREEN?", font(MONO, 34), INK); save(im, "photo_green")
im, d = new(300, 260, "#ded6c4"); d.rectangle((14, 14, 286, 206), fill="#4a3a34"); d.rectangle((100, 40, 200, 196), fill="#d96a52")
for k in range(3): d.rectangle((110, 50+k*48, 190, 90+k*48), fill="#b04a38"); d.rectangle((136, 66+k*48, 164, 74+k*48), fill=CREAM)
mid(d, (150, 232), "CABINET", font(MONO, 34), INK); save(im, "photo_cab")
im, d = new(300, 260, "#f1e2a0"); mid(d, (150, 96), "WHO", font(OBL, 80), INK); mid(d, (150, 184), "BUILT IT?", font(OBL, 52), INK); save(im, "note_who")
im, d = new(360, 150, CREAM); mid(d, (180, 50), "CASE", font(MONO, 44), INK); mid(d, (180, 104), "CLOSED?", font(MONO, 50), RED); save(im, "case")
# ---- Claude
def code(n, lines, bg="#111d2a"):
    im, d = new(640, 420, bg); d.rectangle((0, 0, 640, 34), fill="#22384e")
    y = 58
    for t, c in lines: d.text((24, y), t, font=font(MONO, 40), fill=c); y += 56
    save(im, n)
C1, C2, C3, C4 = "#8fd0ff", "#ffb87a", "#7ee07a", "#ff7a6a"
code("code0", [("fix()", C1), ("  fix_the_fix()", C1), ("    # one line", "#6f8aa0"), ("    # ok, two", "#6f8aa0"), ("  test()", C2), ("PASSED", C3)])
code("code1", [("HOUR 14", C2), ("|||| |||| ||||", C2), ("coffee: 9", C1), ("sleep: 0", C4), ("mood: fine", C3)], "#1a1622")
code("code2", [("+ 1", C3), ("- 1", C4), ("+ 1", C3), ("- 1", C4), ("+ 2", C3), ("sorry", C1)])
im, d = new(300, 300, "#f0d65f"); mid(d, (150, 90), "IT WORKS", font(OBL, 52), INK); mid(d, (150, 160), "DON'T", font(OBL, 62), INK); mid(d, (150, 226), "BREATHE", font(OBL, 54), INK); save(im, "note_works")
# ---- Draper
im, d = new(460, 640, "#efe7d6"); d.rectangle((26, 26, 434, 470), fill="#a8322b"); d.polygon([(26, 470), (434, 150), (434, 250), (26, 570)], fill="#e2ad48"); d.ellipse((250, 70, 390, 210), fill="#efe7d6"); mid(d, (230, 586), "LESS.", font(SER, 76), INK); save(im, "poster_less")
im, d = new(760, 330, "#efe7d6"); f = font(SER, 150)
x = 40
for ch, gap in zip("KERN", (0, 6, 96, 6)): x += gap; d.text((x, 60), ch, font=f, fill=INK); x += d.textlength(ch, font=f)
d.line((330, 250, 420, 250), fill=RED, width=8)
for q in (330, 420): d.line((q, 226, q, 274), fill=RED, width=8)
mid(d, (376, 296), "NO.", font(OBL, 46), RED); save(im, "kern")
im, d = new(400, 300, "#efe7d6")
for k, c in enumerate(["#a8322b", "#e2ad48", "#2f4a57", "#6b4a32", "#d8c7a0", "#59686b"]): d.rectangle((24+(k % 3)*122, 26+(k//3)*130, 124+(k % 3)*122, 132+(k//3)*130), fill=c)
save(im, "swatches")
# ---- the shared rooms
im, d = new(620, 420, "#26352f"); d.rectangle((0, 0, 619, 419), outline="#8a5c36", width=22); mid(d, (310, 92), "DAYS SINCE THE", font(SANS, 50), "#dfe6da"); mid(d, (310, 150), "LAST INCIDENT", font(SANS, 50), "#dfe6da"); mid(d, (310, 284), "0", font(SER, 190), "#f0c665"); save(im, "incident")
for n, t in [("hook_lint", "LINT"), ("hook_guard", "GUARD"), ("hook_budget", "BUDGET")]:
    im, d = new(256, 100, "#b98f45"); mid(d, (128, 50), t, font(SER, 50 if len(t) < 6 else 44), "#2c1c0c"); save(im, n)
im, d = new(300, 220, "#efe9da"); d.line((30, 180, 90, 180, 90, 140, 150, 140, 150, 100, 220, 100), fill="#3b5fa0", width=8); d.ellipse((226, 60, 262, 96), outline="#3b5fa0", width=8); d.line((40, 120, 60, 90, 84, 124), fill="#b5281f", width=8); mid(d, (170, 40), "level??", font(OBL, 40), "#3b5fa0"); save(im, "napkin")
im, d = new(420, 130, "#d9b33c"); [d.polygon([(k*60-30, 130), (k*60, 130), (k*60+40, 0), (k*60+10, 0)], fill=INK) for k in range(9)]; save(im, "tape_warn")
im, d = new(420, 160, CREAM); mid(d, (210, 50), "COFFEE", font(SER, 56), INK); mid(d, (210, 112), "AT OWN RISK", font(MONO, 42), RED); save(im, "coffee")
im, d = new(520, 200, "#e9dcbc"); mid(d, (260, 68), "QA: WORKING", font(MONO, 58), "#7a1f2b"); mid(d, (260, 138), "AS INTENDED", font(MONO, 58), "#7a1f2b"); save(im, "qa_label")
im, d = new(256, 256, "#e9dcbc"); mid(d, (128, 100), "IN", font(MONO, 110), INK); d.rectangle((40, 170, 216, 186), fill=INK); save(im, "in")
im, d = new(420, 160, "#1d2c26"); mid(d, (210, 80), "SHIPPING", font(OBL, 76), "#f0c665"); save(im, "dock")
im, d = new(420, 160, CREAM); mid(d, (210, 50), "SOURCE:", font(MONO, 48), INK); mid(d, (210, 112), "US", font(MONO, 62), RED); save(im, "source_us")
# ---- the arcs
im, d = new(420, 160, CREAM); mid(d, (210, 80), "WET PAINT", font(MONO, 64), RED); save(im, "wet_paint")
im, d = new(300, 380, CREAM); mid(d, (150, 60), "APPROVED", font(OBL, 44), "#2f7a4c"); [d.line((34, 120+k*38, 266, 120+k*38), fill="#c9bb98", width=6) for k in range(6)]; d.rounded_rectangle((30, 150, 270, 260), 14, outline="#2f7a4c", width=12); mid(d, (150, 206), "YES", font(OBL, 80), "#2f7a4c"); save(im, "approved")
for n, t, a in [("arrow_l", "STAIRS", -1), ("arrow_r", "STAIRS", 1)]:
    im, d = new(420, 150, "#e8dfc4"); mid(d, (210+(-a)*46, 76), t, font(SER, 58), INK); x = 210+a*158; d.polygon([(x-a*34, 40), (x+a*36, 75), (x-a*34, 110)], fill=RED); save(im, n)
im, d = new(300, 380, "#efe6c8"); mid(d, (150, 60), "SOURCE", font(SER, 50), INK); mid(d, (150, 190), "ME", font(SER, 110), "#7a3aa0"); mid(d, (150, 310), "see: ME", font(SER, 48), INK); save(im, "source_me")
im, d = new(640, 420, "#3a2608"); pts = [(20, 390), (130, 330), (230, 350), (360, 210), (450, 240), (620, 40)]; d.line(pts, fill="#ffd25a", width=24, joint="curve"); d.polygon([(560, 24), (632, 24), (632, 100)], fill="#ffd25a"); mid(d, (170, 90), "+900%", font(OBL, 100), "#fff0b8"); save(im, "up")
im, d = new(420, 260, "#26222c"); d.line((30, 150, 390, 150), fill="#d8d2e4", width=8); mid(d, (210, 60), "FUN", font(MONO, 64), "#d8d2e4"); mid(d, (210, 214), "not measured", font(MONO, 40), "#8f88a0"); save(im, "fun")
im, d = new(520, 200, "#e9dcbc"); mid(d, (260, 60), "fix: make it", font(MONO, 54), INK); mid(d, (260, 130), "feel better", font(MONO, 54), INK); save(im, "commit")
im, d = new(420, 160, "#dfe4ea"); mid(d, (210, 54), "NO CHAIRS", font(SANS, 62), "#1e2a3e"); mid(d, (210, 116), "REQUIRED", font(SANS, 56), "#1e2a3e"); save(im, "no_chairs")
for n, t in [("ev1", "1"), ("ev2", "2"), ("ev3", "3")]:
    im, d = new(160, 160, "#e6b93a"); mid(d, (80, 80), t, font(SANS, 120), INK); save(im, n)
# night outside the studio window
im = Image.new("RGB", (640, 1000)); d = ImageDraw.Draw(im)
for y in range(1000):
    k = y/1000; d.line((0, y, 640, y), fill=(int(16+30*k), int(26+44*k), int(62+58*k)))
q = random.Random(4)
for k in range(70): x, y = q.randint(0, 639), q.randint(0, 560); d.ellipse((x, y, x+3, y+3), fill="#cdd8f2")
d.ellipse((400, 120, 540, 260), fill="#f4ecd0"); d.ellipse((365, 100, 495, 235), fill=(26, 38, 80))
x = 0
while x < 640:
    w, h = q.randint(60, 120), q.randint(170, 430); d.rectangle((x, 1000-h, x+w, 1000), fill=(14, 18, 40))
    for wy in range(1000-h+24, 990, 44):
        for wx in range(x+14, x+w-16, 30):
            if q.random() < .3: d.rectangle((wx, wy, wx+13, wy+20), fill="#e0a552")
    x += w+q.randint(0, 10)
save(im, "night")

# the prologue's window: first light
im = Image.new("RGB", (640, 480)); d = ImageDraw.Draw(im)
for y in range(480):
    k = y/480; d.line((0, y, 640, y), fill=(int(92+150*k), int(120+74*k), int(168-12*k)))
q = random.Random(8); x = 0
while x < 640:
    w, h = q.randint(60, 120), q.randint(90, 230); d.rectangle((x, 480-h, x+w, 480), fill=(96, 88, 112))
    for wy in range(480-h+18, 470, 36):
        for wx in range(x+12, x+w-14, 28):
            if q.random() < .2: d.rectangle((wx, wy, wx+11, wy+16), fill="#f4d9a0")
    x += w+q.randint(0, 8)
save(im, "dawn")
