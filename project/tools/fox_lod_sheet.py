"""Contact sheet per fox from tools/render_fox_lods.gd output: cut-in / gameplay / distant side by side,
rows: gameplay (battle) framing, close framing, and a flex test (one fixed stress pose on every tier), each 390x844 tile at 1:1 with its
real in-engine triangle count and file size. The gameplay row also carries a 3x nearest-neighbour blow-up
of the fox's own pixels (no new detail, just the phone's pixels made bigger) so the tiers can be compared.
usage: python3 tools/fox_lod_sheet.py   (from project/)"""
import json
import numpy as np
from PIL import Image, ImageDraw, ImageFont

R = 'cast/lod/renders/'
TIERS = [('cutin', 'CUT-IN'), ('gameplay', 'GAMEPLAY LOD'), ('distant', 'DISTANT LOD')]
NAMES = {'blitzo': 'Blitzo', 'claude': 'Claude', 'torque': 'Torque', 'vig': 'Vig'}
F = '/usr/share/fonts/truetype/dejavu/DejaVuSans'
big, mid, small = ImageFont.truetype(F + '-Bold.ttf', 34), ImageFont.truetype(F + '-Bold.ttf', 22), ImageFont.truetype(F + '.ttf', 17)
counts = json.load(open(R + 'counts.json'))

def fox_box(img):
    a = np.asarray(img).astype(int)
    bg = a[:, 8:9, :]                       # each row's background/floor colour at the left edge
    m = np.abs(a - bg).sum(2) > 40
    m[:, :40] = False; m[:, -40:] = False
    m[m.mean(1) > 0.3] = False              # the floor's horizon line, not the fox
    ys, xs = np.nonzero(m)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1

TW, TH, HEAD, GAP = 390, 844, 120, 14
for fox, name in NAMES.items():
    sheet = Image.new('RGB', (GAP + 3 * (TW + GAP), HEAD + 3 * (TH + 70) + 40), '#1d1f23')
    d = ImageDraw.Draw(sheet)
    d.text((GAP, 18), f'{name} — Foxboard LOD ladder (Amendment 1)', font=big, fill='#f2f2f2')
    d.text((GAP, 64), 'Godot 4.8 in-engine, 390×844 portrait, talking idle @1.1 s, engine auto-LOD off. '
                      'Counts read from the imported meshes.', font=small, fill='#b9bcc3')
    box = fox_box(Image.open(f'{R}{fox}_cutin_gameplay.png').convert('RGB'))
    for row, (framing, label) in enumerate([('gameplay', 'gameplay framing (battle shot)'), ('close', 'close framing (head & shoulders)'),
                                         ('flex', 'flex test (fixed stress pose)')]):
        y0 = HEAD + row * (TH + 70)
        for col, (tier, tl) in enumerate(TIERS):
            x0 = GAP + col * (TW + GAP)
            im = Image.open(f'{R}{fox}_{tier}_{framing}.png').convert('RGB')
            if framing == 'gameplay':
                x1, y1, x2, y2 = box
                pad = 6
                crop = im.crop((x1 - pad, y1 - pad, x2 + pad, y2 + pad))
                z = crop.resize((crop.width * 3, crop.height * 3), Image.NEAREST)
                zx, zy = (TW - z.width) // 2, TH - z.height - 30
                im.paste(z, (zx, zy))
                ImageDraw.Draw(im).rectangle((zx - 1, zy - 1, zx + z.width, zy + z.height), outline='#e8c547')
                ImageDraw.Draw(im).text((zx, zy + z.height + 4), '3× blow-up of the pixels above', font=small, fill='#e8c547')
            sheet.paste(im, (x0, y0 + 60))
            c = counts[fox][tier]
            d.text((x0, y0 + 4), f'{tl}', font=mid, fill='#f2f2f2')
            d.text((x0, y0 + 32), f'{c["tris"]:,} tris · {c["bytes"] / 1e6:.2f} MB · {label.split(" (")[0]}', font=small, fill='#e8c547')
    sheet.save(f'{R}{fox}_lod_sheet.png', optimize=True)
    print('sheet', fox)
