#!/usr/bin/env python3
"""Paints the menus' three materials: walnut, brass and enamel. From project/:  python3 tools/skin/make_skin.py
Each is a grey picture that tiles in both directions; skin/plate.gd gives it its colour. Nothing is downloaded:
every grain and scratch is filtered noise, with the same loose brush work as the rooms (tools/sets/setlib.py)."""
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(33)
fy = np.fft.fftfreq(N)[:, None] * N
fx = np.fft.fftfreq(N)[None, :] * N


def noise(sx, sy, tilt=0.0):
    """Smooth noise that tiles; sx and sy are how long its shapes are along x and y, in pixels."""
    a = np.deg2rad(tilt)
    u, v = fx * np.cos(a) + fy * np.sin(a), -fx * np.sin(a) + fy * np.cos(a)
    f = np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-0.5 * ((u * sx / N) ** 2 + (v * sy / N) ** 2) * (2 * np.pi / 2.4) ** 2)
    out = np.real(np.fft.ifft2(f))
    return (out - out.mean()) / out.std()


def save(name, grey):
    g = np.clip(grey, 0, 1)
    Image.fromarray((g * 255).astype(np.uint8)).convert("RGB").save(f"skin/{name}.png")
    print(name, "%.2f to %.2f" % (g.min(), g.max()), "mean %.2f" % g.mean())


def bands(n, sharp):
    return (1 - np.abs(np.sin(n))) ** sharp


# Walnut: rings pulled long by the plane, pores, then a few dry brush strokes with the grain.
warp = noise(300, 40) * 1.0 + noise(120, 12) * 0.22
y = np.arange(N)[:, None] / N
rings = bands(np.pi * 13 * y + warp, 1.3)
pores = np.clip(noise(26, 1.1) - 1.35, 0, 1.5)
strokes = noise(120, 5, 1.0)
walnut = 0.86 - 0.20 * rings - 0.14 * pores + 0.045 * strokes + 0.045 * noise(160, 90)
save("walnut", walnut)

# Brass: rubbed along its length, a little tarnish, bright scratches.
brass = 0.86 + 0.030 * noise(150, 1.0) + 0.025 * noise(60, 2.2) - 0.055 * np.clip(noise(46, 34) - 0.3, 0, 2) \
    + 0.10 * np.clip(noise(40, 0.8, 7) - 2.6, 0, 1)
save("brass", brass)

# Enamel: brushed on thick, so it pools and shows the strokes.
enamel = 0.90 + 0.030 * noise(70, 9, 3) + 0.018 * noise(24, 3, -4) + 0.030 * noise(120, 80) \
    - 0.10 * np.clip(noise(3, 3) - 3.1, 0, 1)
save("enamel", enamel)
