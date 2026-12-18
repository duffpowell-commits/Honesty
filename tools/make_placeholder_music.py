"""Placeholder battle and boss loops for the Slop Wars campaign until Vig's tracks land.
Pure synthesis (numpy), written as WAV then encoded to OGG with ffmpeg. Deterministic.
  python3 tools/make_placeholder_music.py project/campaign/audio
"""
import sys, subprocess, wave, numpy as np
SR = 32000
def note(f, t, kind="saw"):
    ph = np.cumsum(np.full(len(t), f / SR))
    if kind == "saw":
        return 2 * (ph % 1) - 1
    if kind == "sq":
        return np.sign(np.sin(2 * np.pi * ph))
    return np.sin(2 * np.pi * ph)
def env(n, a=0.005, r=0.12):
    t = np.arange(n) / SR
    return np.minimum(1, t / a) * np.exp(-t / r)
def track(bpm, root, prog, bars, boss=False):
    beat = 60 / bpm
    step = beat / 4
    total = int(bars * 4 * beat * SR)
    out = np.zeros(total)
    sn = int(step * SR)
    rng = np.random.default_rng(3 if boss else 1)
    noise = rng.uniform(-1, 1, sn * 2)
    for bar in range(bars):
        chord = prog[bar % len(prog)]
        for s in range(16):
            i = (bar * 16 + s) * sn
            t = np.arange(sn) / SR
            # bass: driving eighths on the chord root
            if s % 2 == 0:
                f = root * 2 ** (chord[0] / 12) / 2
                out[i:i + sn] += 0.32 * note(f, t, "saw") * env(sn, r=0.09)
            # arp
            f = root * 2 ** ((chord[s % 3] + (12 if s % 8 >= 4 else 0)) / 12) * 2
            out[i:i + sn] += 0.11 * note(f, t, "sq") * env(sn, r=0.05)
            # kick / snare / hat
            if s % 4 == 0:
                k = np.sin(2 * np.pi * np.cumsum(np.linspace(150, 45, sn) / SR)) * env(sn, r=0.08)
                out[i:i + sn] += 0.55 * k
            if s % 8 == 4:
                out[i:i + sn] += 0.25 * noise[:sn] * env(sn, r=0.06)
            out[i:i + sn] += 0.05 * noise[sn:2 * sn] * env(sn, a=0.001, r=0.015)
            if boss and s % 16 == 0:
                f = root * 2 ** (chord[0] / 12) / 4
                long = int(beat * 4 * SR)
                tt = np.arange(min(long, total - i)) / SR
                out[i:i + len(tt)] += 0.18 * note(f, tt, "sin") * np.exp(-tt / 1.2)
    out /= np.max(np.abs(out)) * 1.1
    return (out * 32767).astype(np.int16)
def write(path, data):
    with wave.open(path + ".wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path + ".wav", "-c:a", "libvorbis", "-q:a", "3", path + ".ogg"], check=True)
    import os; os.remove(path + ".wav")
d = sys.argv[1]
write(d + "/battle_loop", track(150, 110.0, [[0, 3, 7], [-4, 0, 3], [-2, 2, 5], [-5, -1, 2]], 16))
write(d + "/boss_loop", track(164, 98.0, [[0, 3, 7], [1, 4, 8], [-2, 1, 5], [-1, 3, 6]], 16, boss=True))
