"""Changes the words on the Focus Leech's jug in the baked texture (foes/leech.webp), without a rebake.
Duff, Dec 22 2026: the game says Focus, not Context, everywhere. art.py jug_label() says the same for the next
bake. The label is baked twice: on the front (turned round) and on the back of the glass (upside down).
Needs Pillow and numpy. Run once from project/:  python3 tools/foes/relabel_leech.py"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
Z = 8                                  # drawn this much larger, then reduced
AT = (636, 455)                        # the corner of the patch both labels are in
WORDS = [("FOCUS", "DejaVuSerif-Bold", 98, "#1d5f68"), ("3 DROPS LEFT", "DejaVuSansMono-Bold", 58, "#b5281f")]
SIDES = [("back", (160, 165, 950, 378)), ("front", (160, 520, 950, 735))]     # inside each border, in patch*Z
im = Image.open("foes/leech.webp").convert("RGB")
px = np.asarray(im).astype(float).copy()
for side, box in SIDES:
    x0, y0, x1, y1 = [int(round(v / Z)) for v in box]
    x0 += AT[0]; x1 += AT[0]; y0 += AT[1]; y1 += AT[1]
    part = px[y0:y1, x0:x1]
    left, right = part[:, 0:3].mean(1, keepdims=True), part[:, -3:].mean(1, keepdims=True)
    t = np.linspace(0, 1, x1 - x0)[None, :, None]
    clean = left * (1 - t) + right * t                                         # the paper, row by row
    w, h = (x1 - x0) * Z, (y1 - y0) * Z
    ink = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(ink)
    for (words, face, size, color), y in zip(WORDS, (.33, .78)):
        d.text((w / 2, h * y), words, font=ImageFont.truetype(f"fonts/{face}.ttf", size), fill=color, anchor="mm")
    ink = ink.transpose(Image.ROTATE_180 if side == "front" else Image.FLIP_TOP_BOTTOM).resize((x1 - x0, y1 - y0), Image.LANCZOS)
    a = np.asarray(ink).astype(float); alpha = a[..., 3:] / 255 * .92
    shade = clean / np.array([[[230, 218, 189]]])                              # keep the baked light on the ink
    px[y0:y1, x0:x1] = clean * (1 - alpha) + a[..., :3] * shade.clip(0, 1.1) * alpha
Image.fromarray(px.clip(0, 255).astype("uint8")).save("foes/leech.webp", quality=95, method=6)
