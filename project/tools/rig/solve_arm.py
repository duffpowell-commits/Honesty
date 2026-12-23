#!/usr/bin/env python3
"""Works out the arm poses of the hand-built foxes and writes episode/arm_poses.gd.

    python3 tools/rig/solve_arm.py          (from project/; needs numpy and scipy)

A pose is written once, below, as where the wrist is, where the paw aims and where its back faces. It is solved for
each fox on his own arms and body: Torque's forearm is 0.165 m and Vig's 0.288, so one set of angles can't put both
their paws on their chins. Places are seen from the shoulder: out to the side, forward, up, in metres.
After changing a pose, look at it on every fox, close up and from the side, before believing it.
"""
import numpy as np
from scipy.optimize import least_squares

A = np.array
OUT = "episode/arm_poses.gd"
# Measured on the models: shoulder from the middle, upper arm, forearm; the chin (forward, up from the shoulder);
# how far the chest and belly stand out at 0, -0.1, -0.2 and -0.3 m; half the body's width at the hip; coat thickness.
FOXES = {
    "vig": dict(sx=.195, l1=.253, l2=.288, chin=(.153, .138), front=(.175, .186, .185, .191), hip=.160, coat=0.),
    "blitzo": dict(sx=.214, l1=.241, l2=.187, chin=(.119, .137), front=(.150, .162, .164, .160), hip=.175, coat=.012),
    "torque": dict(sx=.232, l1=.254, l2=.165, chin=(.114, .192), front=(.165, .176, .176, .189), hip=.185, coat=.016),
    "claude": dict(sx=.221, l1=.231, l2=.192, chin=(.118, .145), front=(.150, .178, .189, .175), hip=.160, coat=.006),
    "draper": dict(sx=.195, l1=.253, l2=.288, chin=(.162, .139), front=(.175, .214, .213, .210), hip=.215, coat=.006),
}
unit = lambda v: A(v, float) / np.linalg.norm(v)


def along(forward, out):
    f, o = np.radians(forward), np.radians(out)
    return A([np.sin(o), np.sin(f) * np.cos(o), -np.cos(f) * np.cos(o)])


def solve(fox, wrist, aim, back, out=14.0):
    """-> eight numbers (see ARMS in episode/acting.gd), wrist off by m, wrist bend in degrees"""
    up, low = fox["l1"], fox["l2"]
    place = lambda p: up * along(p[0], p[1]) + low * along(p[0] + p[2], p[1] - p[3])
    d = unit(aim)
    off = lambda p: np.degrees(np.arccos(np.clip(along(p[0] + p[2], p[1] - p[3]) @ d, -1, 1)))
    cost = lambda p: np.r_[(place(p) - A(wrist)) * 60, (p[1] - out) * .012, (p[3] - 10) * .002, max(0, off(p) - 40) * .03]
    starts = ([10, 15, 60, 20], [40, 20, 100, 30], [90, 20, 60, 10], [-10, 40, 90, 60], [120, 20, 40, 0])
    best = min((least_squares(cost, s, bounds=([-50, -20, 3, -70], [175, 95, 132, 125])) for s in starts), key=lambda s: s.cost)
    arm, side, elbow, inward = best.x
    bend = (np.degrees(np.arctan2(d[1], -d[2])) - (arm + elbow) + 180) % 360 - 180
    aside = np.degrees(np.arcsin(d[0])) - (side - inward)
    d = along(arm + elbow + bend, side - inward + aside)
    rest = A([1., .28, .05])
    rest = unit(rest - d * (rest @ d))
    want = unit(A(back, float) - d * (A(back, float) @ d))
    roll = -np.degrees(np.arctan2(np.cross(rest, want) @ d, rest @ want))
    return [float(v) for v in (arm, side, elbow, inward, bend, roll, aside)], np.linalg.norm(place(best.x) - A(wrist)), off(best.x)


def poses(f):
    """pose -> {arm: (wrist, aim, back, how far out the elbow likes to be, shoulder raised, paw 0 relaxed 1 open 2 pointing)}
    R is the arm on the fox's own left, as in acting.gd."""
    short = f["l1"] + f["l2"] < .5
    reach = (f["l1"] + f["l2"]) / .541
    pick = lambda long, small: small if short else long
    ahead = lambda z: float(np.interp(z, (-.3, -.2, -.1, 0.), f["front"][::-1])) + f["coat"]
    free = lambda o, n, z: A([o, n, z]) * reach
    on = lambda x, z, clear: A([x - f["sx"], ahead(z) + clear, z])                       # in front of the body, x from the middle
    face = lambda x, n, z: A([x - f["sx"], max(f["chin"][0] + n, ahead(0.) + .02), f["chin"][1] + z])       # by the chin
    hip = lambda z: A([f["hip"] - f["sx"] + pick(-.012, .045) + f["coat"], .03, z])
    p = {}
    p["point"] = dict(R=(free(-.03, .40, -.13), (-.05, 1, .02), (.45, 0, .9), 14, 0, 2))
    p["point_up"] = dict(R=(free(.06, .20, .05), (.02, .10, 1), (.35, -.9, 0), 22, 0, 2))
    hold = (on(pick(-.045, .03), -.19, .02), (-1, .1, .12), (.1, .9, .3), 12, 0, 0)
    p["think"] = dict(R=(face(.065, .045, -.115), (-.35, .0, .9), (.6, .7, .1), 26, 0, 0), L=hold)
    clasp = (on(.055, -.17, .04), (-.55, .6, .55), (.8, .5, .1), 20, 0, 0)
    p["steeple"] = dict(R=clasp, L=clasp)
    p["cross"] = dict(R=(on(pick(-.095, .0), -.12, pick(.020, .030)), (-1, -.05, .15), (.1, .95, .3), 14, 0, 0),
                      L=(on(pick(-.075, .01), pick(-.165, -.175), pick(.048, .075)), (-1, -.1, .1), (.1, .95, .2), 12, 0, 0))
    p["facepalm"] = dict(L=(face(.085, .10, -.02), (-.45, -.15, .9), (.4, .9, .1), 30, 0, 1))
    grab = (face(.20, -.07, .14), (-.45, -.40, .8), (.8, .3, .5), 54, 4, 0)
    p["head_grab"] = dict(R=grab, L=grab)
    shrug = (free(.09, .19, -.27), (.45, .85, .1), (.1, -.2, -1), 16, 9, 1)
    p["shrug"] = dict(R=shrug, L=shrug)
    high = (free(.07, .10, .40), (-.1, .05, 1), (.6, -.7, .1), 30, 6, 0)
    p["arms_up"] = dict(R=high, L=high)
    p["recoil"] = dict(R=(free(.0, .22, -.05), (.05, .35, .93), (.45, -.85, .3), 22, 6, 1), L=(free(.02, .24, -.09), (.05, .35, .93), (.45, -.85, .3), 24, 6, 1))
    p["stamp_up"] = dict(R=(free(-.02, .12, .38), (-.1, .5, .85), (.4, -.6, .7), 24, 5, 0))
    p["stamp_down"] = dict(R=(free(-.05, .33, -.22), (-.05, .75, -.65), (.4, .5, .75), 14, 0, 0))
    keys = (on(.13, -.22, pick(.11, .075)), (-.15, 1, -.12), (.1, .1, 1), 14, 0, 0)
    p["type"] = dict(R=keys, L=keys)
    p["scan"] = dict(R=(face(.105, .12, -.105), (-.25, .4, .85), (.75, .2, 0), 20, 0, 0), L=hold)
    pen = (on(.105, -.21, pick(.08, .06)), (-.45, .85, -.3), (.6, .3, .75), 16, 0, 0)
    pad = (on(.075, -.22, pick(.055, .045)), (-.5, .8, .1), (.3, 0, -.9), 14, 0, 1)
    p["write"] = dict(R=pen, L=pad)
    p["sign"] = dict(R=pen, L=pad)
    p["present"] = dict(R=(free(.10, .24, -.22), (.35, .9, .12), (.35, -.2, -.9), 14, 0, 1))
    out = (on(.125, -.17, pick(.085, .065)), (-.3, .9, .2), (.7, .3, -.5), 14, 0, 0)
    p["hold_out"] = dict(R=out, L=out)
    look = (on(.145, -.15, pick(.085, .065)), (-.15, .9, .35), (0, -.3, -1), 12, 0, 1)
    p["check_hands"] = dict(R=look, L=look)
    p["stumble"] = dict(R=(free(.30, .12, -.18), (.75, .4, .0), (.1, .1, 1), 40, 5, 1), L=(free(.30, .17, -.12), (.6, .6, .15), (.1, .1, 1), 40, 5, 1))
    p["reach"] = dict(R=(free(-.04, .45, -.08), (-.05, 1, -.05), (.5, 0, .85), 12, 0, 0))
    side = (hip(pick(-.345, -.27)), (pick(-.55, -.35), pick(.55, .62), pick(-.5, -.62)), (.8, .2, .5), 46, 0, 0)
    p["hero"] = dict(R=side, L=side)
    p["stop"] = dict(R=(free(-.01, .33, -.03), (0, .35, .95), (.1, -.95, .35), 16, 0, 1))
    p["salute"] = dict(R=(face(.205, -.02, .10), (-.50, .10, .80), (.45, .75, .3), 52, 0, 1))
    p["sticker"] = dict(R=(free(-.06, .38, -.15), (-.1, 1, .1), (.5, .1, .85), 14, 0, 0))
    return p


HEAD = '''extends RefCounted
## Written by tools/rig/solve_arm.py: every arm pose, solved for each fox on his own arms. Don't edit by hand.
## The nine numbers are explained at HANG in episode/acting.gd. Order: Vig, Blitzo, Torque, Claude, Draper.

const POSES := [
'''


def main():
    rows = HEAD
    for name, fox in FOXES.items():
        rows += "\t{  # %s\n" % name.capitalize()
        for pose, arms in poses(fox).items():
            cells = []
            for arm, (wrist, aim, back, elbow, lift, paw) in arms.items():
                n, far, bent = solve(fox, wrist, aim, back, elbow)
                if far > .025 or bent > 62:
                    print("%s %s %s: wrist %.0f mm off, bent %.0f degrees" % (name, pose, arm, far * 1000, bent))
                cells.append('"%s": %s' % (arm, [round(v) for v in n] + [lift, paw]))
            rows += '\t\t"%s": {%s},\n' % (pose, ", ".join(cells))
        rows += '\t\t"slump": {"R": [9, 8, 10, 4, 6, 0, 0, -7, 0], "L": [9, 8, 10, 4, 6, 0, 0, -7, 0]},\n\t},\n'
    open(OUT, "w").write(rows + "]\n")


if __name__ == "__main__":
    main()
