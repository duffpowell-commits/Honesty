#!/usr/bin/env python3
"""Synthesises every sound the episode uses, from arithmetic: no samples, no recordings, no
third-party audio. Run from project/:  python3 tools/make_episode_audio.py
Writes episode/audio/*.wav and office_loop.ogg (needs numpy; ffmpeg for the .ogg)."""
import numpy as np, wave, subprocess, os
R = 22050
OUT = "episode/audio"
rng = np.random.default_rng(7)

def t(sec): return np.arange(int(R * sec)) / R
def env(x, a=0.005, r=0.08):
    n = len(x); e = np.ones(n)
    na, nr = min(n, max(1, int(R * a))), min(n, max(1, int(R * r)))
    e[:na] = np.linspace(0, 1, na); e[-nr:] *= np.linspace(1, 0, nr)
    return x * e
def decay(x, k): return x * np.exp(-k * np.arange(len(x)) / R)
def sweep(f0, f1, sec, shape=np.sin):
    f = np.linspace(f0, f1, int(R * sec)); return shape(2 * np.pi * np.cumsum(f) / R)
def noise(sec): return rng.uniform(-1, 1, int(R * sec))
def lowpass(x, k):
    y = np.zeros_like(x); acc = 0.0
    for i, v in enumerate(x):
        acc += k * (v - acc); y[i] = acc
    return y
def note(f, sec, k=6.0, bright=0.3):
    x = t(sec); return decay(np.sin(2 * np.pi * f * x) + bright * np.sin(4 * np.pi * f * x), k)
def seq(parts):
    return np.concatenate(parts)
def mix(*xs):
    n = max(len(x) for x in xs); out = np.zeros(n)
    for x in xs: out[:len(x)] += x
    return out
def save(name, x, gain=0.8):
    x = x / max(1e-9, np.max(np.abs(x))) * gain
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())

os.makedirs(OUT, exist_ok=True)
save("tap", env(decay(sweep(900, 700, 0.06), 30)), 0.5)
save("good", env(seq([note(660, 0.11), note(990, 0.24)])), 0.6)
save("bad", env(decay(sweep(230, 130, 0.32, lambda p: np.sign(np.sin(p))) * 0.6 + sweep(233, 133, 0.32) , 4)), 0.5)
save("boom", env(mix(decay(lowpass(noise(1.0), 0.08), 3.5) * 2.0, decay(sweep(120, 38, 1.0), 3.0)), 0.002, 0.3), 0.95)
save("stamp", env(mix(decay(sweep(170, 70, 0.16), 22), decay(lowpass(noise(0.05), 0.5), 60) * 0.7), 0.001, 0.03), 0.8)
w = noise(0.6); save("whoosh", env(lowpass(w, 0.25) * np.sin(np.pi * t(0.6) / 0.6) ** 2, 0.05, 0.2), 0.5)
save("down", env(decay(sweep(620, 70, 0.9) * (1 + 0.3 * np.sin(2 * np.pi * 9 * t(0.9))), 1.5), 0.01, 0.3), 0.6)
save("up", env(mix(seq([note(f, 0.1, 3.0) for f in (330, 440, 554, 660, 880)]), np.concatenate([np.zeros(int(R * 0.45)), decay(sweep(880, 1760, 0.5), 4) * 0.5])), 0.005, 0.2), 0.6)
p = np.zeros(int(R * 0.6))
for i in range(14):
    s = int(R * (0.02 + i * 0.04)); tick = decay(lowpass(noise(0.02), 0.6), 120); p[s:s + len(tick)] += tick * (0.6 + 0.4 * (i % 3 == 0))
save("print", mix(p, 0.15 * sweep(300, 320, 0.6, lambda q: np.sign(np.sin(q))) * np.hanning(int(R * 0.6))), 0.5)
save("win", env(mix(seq([note(f, 0.13, 3.0) for f in (523, 659, 784)] + [note(1047, 0.6, 3.0)]), seq([np.zeros(int(R * 0.39)), note(523, 0.6, 3.0) * 0.5, ])), 0.005, 0.2), 0.7)
save("lose", env(seq([note(f, 0.26, 4.0, 0.6) for f in (392, 349, 262)]), 0.005, 0.2), 0.6)
save("scan", env(sweep(420, 1500, 0.5) * (0.6 + 0.4 * np.sin(2 * np.pi * 22 * t(0.5))), 0.02, 0.12), 0.4)
save("creak", env(sweep(95, 70, 0.7, lambda q: 2 * ((q / (2 * np.pi)) % 1) - 1) * (0.5 + 0.5 * np.sin(2 * np.pi * 5 * t(0.7))) , 0.08, 0.25), 0.45)

# The office loop: 16 bars at 104 bpm, a soft bass and a pentatonic pluck, written out by hand.
beat = 60 / 104; bars = 8; total = int(R * beat * 4 * bars); loop = np.zeros(total)
def put(x, at, gain=1.0):
    s = int(R * at) % total; n = min(len(x), total - s); loop[s:s + n] += x[:n] * gain; loop[:len(x) - n] += x[n:] * gain
roots = [110.0, 110.0, 146.83, 130.81, 110.0, 110.0, 98.0, 130.81]
penta = [220.0, 261.63, 293.66, 329.63, 392.0, 440.0, 523.25]
tune = [0, 2, 4, 2, 3, -1, 2, -1,  4, 5, 4, 2, 3, -1, 0, -1,  2, 4, 5, 6, 5, 4, 2, -1,  3, 2, 0, 2, 0, -1, -1, -1]
for b in range(bars):
    for q in range(4):
        at = (b * 4 + q) * beat
        if q in (0, 2): put(note(roots[b] / 2, beat * 0.9, 5.0, 0.5), at, 0.9)
        if q in (1, 3): put(decay(lowpass(noise(0.04), 0.7), 90), at, 0.18)
        put(decay(lowpass(noise(0.02), 0.9), 160), at + beat / 2, 0.1)
for i, n in enumerate(tune):
    if n >= 0: put(note(penta[n], beat * 0.9, 7.0, 0.2), i * beat, 0.42)
save("office_loop", loop, 0.6)
try:
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"{OUT}/office_loop.wav", "-c:a", "libvorbis", "-q:a", "3", f"{OUT}/office_loop.ogg"], check=True)
    os.remove(f"{OUT}/office_loop.wav")
except Exception as e:
    print("no ogg:", e)
print(sorted(os.listdir(OUT)))
