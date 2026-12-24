#!/usr/bin/env python3
"""count.py: does background show inside a fox now where it didn't before the models were split?

outline_<fox>_before.png and _after.png are the outlines, one white pixel per fox pixel, cut from 1170x540
pictures: a row for each distance (2.2, 4, 7, 12, 20, 34 m), a column for each of 8 sides, walking, blinking
and opening his mouth. A pixel counts when it was fox before, is background now, and at least 7 of the 8
round it are still fox. A crack would be a run of them.    python3 count.py   (needs numpy and Pillow)"""
import os
import numpy as np
from PIL import Image
W, H = 600, 540
FAR = [2.2, 4, 7, 12, 20, 34]
here = os.path.dirname(os.path.abspath(__file__))
total = fox_px = longest = shots = 0
for fox in ["vig", "blitzo", "torque", "claude", "draper"]:
    was, now = [np.asarray(Image.open(f"{here}/outline_{fox}_{t}.png").convert("1")) for t in ("before", "after")]
    for d in range(6):
        for s in range(8):
            a, b = [x[d * H:(d + 1) * H, s * W:(s + 1) * W] for x in (was, now)]
            pad = np.pad(b, 1).astype(int)
            near = sum(np.roll(pad, (i, j), (0, 1)) for i in (-1, 0, 1) for j in (-1, 0, 1) if i or j)[1:-1, 1:-1]
            new = np.argwhere(a & ~b & (near >= 7))
            shots += 1; fox_px += int(b.sum()); total += len(new)
            if len(new):
                run = max(sum(abs(p - q).max() <= 1 for q in new) for p in new)
                longest = max(longest, run)
                print(f"{fox:7s} {FAR[d]:4} m  side {s}  {int(b.sum()):6d} fox pixels  {len(new)} new background, at x,y {[(int(x), int(y)) for y, x in new]}")
print(f"TOTAL {total} pixels in {shots} pictures, {fox_px} fox pixels. Most in a run: {longest}.")
