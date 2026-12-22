#!/usr/bin/env python3
"""Works out the numbers for an arm pose in episode/acting.gd (ARMS, STAND, SAY, ASK) from where the paw should be.

    python3 tools/rig/solve_arm.py  0.03 0.13 -0.40   -0.35 0.6 -0.75   0.85 0.4 0.2   20
                                    wrist             paw aims          its back faces  arm out

Everything is seen from the shoulder: out to the side, forward, up; the wrist in metres. `arm out` is how far
from the body the upper arm would like to be, in degrees. Prints the first eight numbers of a pose (the ninth is
the paw: 0 relaxed, 1 open, 2 one finger out), how far off the wrist is in mm, and how much the wrist bends.
Needs numpy and scipy.
"""
import sys
import numpy as np
from scipy.optimize import least_squares

A = np.array
UPPER, LOWER = .253, .288          # m, the crew's upper arm and forearm
unit = lambda v: A(v, float) / np.linalg.norm(v)


def along(forward, out):
    f, o = np.radians(forward), np.radians(out)
    return A([np.sin(o), np.sin(f) * np.cos(o), -np.cos(f) * np.cos(o)])


def solve(wrist, aim, back, out=14.0):
    reach = lambda p: UPPER * along(p[0], p[1]) + LOWER * along(p[0] + p[2], p[1] - p[3])
    cost = lambda p: np.r_[(reach(p) - A(wrist)) * 60, (p[1] - out) * .012, (p[3] - 10) * .002]
    starts = ([10, 15, 60, 20], [40, 20, 100, 30], [90, 20, 60, 10], [-10, 40, 90, 60], [120, 20, 40, 0])
    best = min((least_squares(cost, s, bounds=([-60, -25, 3, -70], [175, 95, 150, 125])) for s in starts), key=lambda s: s.cost)
    arm, side, elbow, inward = best.x
    d = unit(aim)
    bend = (np.degrees(np.arctan2(d[1], -d[2])) - (arm + elbow) + 180) % 360 - 180
    aside = np.degrees(np.arcsin(d[0])) - (side - inward)
    d = along(arm + elbow + bend, side - inward + aside)
    rest = A([1., .28, .05])
    rest = unit(rest - d * (rest @ d))
    want = A(back, float)
    want = unit(want - d * (want @ d))
    roll = -np.degrees(np.arctan2(np.cross(rest, want) @ d, rest @ want))
    wrist_bend = np.degrees(np.arccos(np.clip(along(arm + elbow, side - inward) @ d, -1, 1)))
    return [round(float(v)) for v in (arm, side, elbow, inward, bend, roll, aside, 0)], round(1000 * np.linalg.norm(reach(best.x) - A(wrist))), round(wrist_bend)


if __name__ == "__main__":
    v = [float(x) for x in sys.argv[1:]]
    if len(v) not in (9, 10):
        sys.exit(__doc__)
    numbers, off, bent = solve(v[0:3], v[3:6], v[6:9], *(v[9:]))
    print(numbers, "wrist off by %d mm, bent %d degrees" % (off, bent))
