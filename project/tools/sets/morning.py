"""The studio's windows on the morning of the prologue: campaign/arena.gd hangs this over the baked night while the
prologue's fights are on, so they're fought in the same light as the scenes around them (decals.py "dawn", taller).
    python3 tools/sets/morning.py          writes sets/morning.webp"""
import os, random
from PIL import Image, ImageDraw
W, H = 320, 500
im = Image.new("RGB", (W, H)); d = ImageDraw.Draw(im)
for y in range(H):
    k = y/H; d.line((0, y, W, y), fill=(int(104+140*k), int(134+66*k), int(180-14*k)))
q = random.Random(8); x = 0
while x < W:
    w, h = q.randint(30, 60), q.randint(85, 215); d.rectangle((x, H-h, x+w, H), fill=(108, 100, 124))
    for wy in range(H-h+12, H-5, 22):
        for wx in range(x+7, x+w-8, 15):
            if q.random() < .2: d.rectangle((wx, wy, wx+6, wy+10), fill="#f4d9a0")
    x += w+q.randint(0, 4)
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../sets/morning.webp"), quality=88)
