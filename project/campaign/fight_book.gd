extends RefCounted
## What each fox does in a fight: his stance and his moves, as poses in time. fight_moves.gd plays them.
##
## A move is keys: [seconds, easing, pose]. The easing is how he gets there from the key before: "s" smooth, "i" winds
## up, "o" goes and settles, "x" snaps, "l" even, "b" overshoots. A pose names only what isn't as in his stance:
##   hip   [right -/left +, up, forward] metres         turn  [lean forward, turn left, tilt right] degrees, the hips
##   chest, head  the same three, each on top of the part below
##   al, ar  his left and right arm: a name from ARM, or the nine numbers explained at HANG in episode/acting.gd
##   fl, fr  his paws: metres from where they stand at rest, then toes down, toes out to his left
##   tail  [down, left]     spin [forward, left, right] the whole fox about his middle
## `hit` is when it lands. `go` and `back` are when he leaves his spot and when he is home, and he has to be off the
## floor in between. `hop` is how high that takes him. `trail` is which paw draws in the air, and when.
##
## The crew: Vig is measured, open palms and one clean line. Blitzo throws all of himself and has to catch up with it.
## Torque boxes from behind a shut guard. Claude leads with the wrong hand and works fast and low. Draper fences with
## his free paw, and the other one never leaves his scarf.

const ARM := {
	"hang": [1, 11, 17, 6, 8, 0, 0, 0, 0],
	"guard": [40, 16, 104, 30, -8, 34, 8, 3, 0],         # a fist by the chin
	"shell": [62, 8, 92, 26, -14, 30, 6, 8, 0],          # both of them: nothing gets in
	"low": [14, 22, 84, 26, 0, 44, 8, 0, 0],             # a loose fist at the ribs
	"ready": [44, 10, 52, 16, 22, 84, 8, 2, 1],          # an open paw held out
	"heart": [16, 14, 104, 46, 8, 60, 6, 0, 1],          # an open paw at the chest
	"cock": [-42, 26, 122, 10, 0, 60, 0, 6, 0],          # drawn back to the ribs
	"wild": [-62, 48, 40, 4, 0, 60, 0, 6, 0],            # drawn back as far as it goes
	"punch": [84, -6, 4, 8, 0, 66, 0, 10, 0],
	"palm": [82, -4, 6, 8, 62, 98, 0, 8, 1],
	"hook": [84, 24, 24, 62, 6, 62, 14, 8, 0],           # round and across
	"across": [66, -4, 52, 74, 0, 40, 10, 6, 0],         # loaded over the other shoulder
	"whip": [70, 74, 8, 2, 0, 70, 0, 8, 1],              # and thrown out from there
	"wide": [22, 82, 8, 4, 0, 70, 0, 4, 1],
	"back": [-38, 58, 14, 0, 0, 60, 0, 2, 1],
	"dip": [-24, 18, 58, 10, 0, -40, 0, -6, 0],          # down by the knee, for an uppercut
	"upper": [128, 2, 46, 14, 0, -50, 0, 10, 0],
	"over": [160, 14, 56, 16, 0, 60, 0, 10, 0],          # behind the head
	"high": [164, 14, 8, 6, 0, 60, 0, 10, 0],            # straight up
	"slam": [56, 2, 6, 14, -10, 60, 0, 2, 0],
	"floor": [34, 6, 4, 10, -8, 60, 0, -4, 0],
	"poke": [86, -6, 2, 4, 0, 50, 0, 10, 2],
	"cross": [58, 4, 96, 62, 0, 40, 4, 6, 0],
	"signal": [96, 30, 4, 2, 0, 80, 0, 6, 1],
	"v": [150, 34, 8, 0, 0, 60, 0, 10, 1],
	"fist": [112, 26, 72, 10, 0, 0, 0, 8, 0],            # up beside the head, elbow bent
	"prop": [-46, 26, 6, 0, 64, 90, 0, 6, 1],            # leaning on it, behind him
	"limp": [16, 14, 22, 8, 12, 0, 0, -8, 0],
	"flail": [58, 66, 34, 8, 0, 70, 0, 8, 1],
	"hip": [-15, 44, 37, 95, 26, 41, 14, 0, 0],
	"scarf": [3, 14, 83, 44, -33, 24, -23, 0, 0],
	"keys": [24, 10, 66, 26, -8, 80, 14, 0, 0],
	"brow": [78, 22, 118, 70, 10, 0, 0, 6, 0],
	"salute": [92, 48, 84, 86, 0, -33, 7, 4, 1],
}

const STANCE := {
	"vig": {"hip": [0.0, -0.075, 0.02], "turn": [4, -24, 0], "chest": [2, -4, 0], "head": [-2, 26, 0], "al": "ready", "ar": "heart",
		"fl": [0.03, 0, 0.17, 0, 6], "fr": [-0.05, 0, -0.17, 0, -36], "tail": [-6, 8], "spin": [0, 0, 0]},
	"blitzo": {"hip": [0.0, -0.1, 0.0], "turn": [10, -14, 0], "chest": [10, -6, 0], "head": [-12, 18, -4], "al": "low", "ar": "low",
		"fl": [0.1, 0, 0.12, 0, 14], "fr": [-0.12, 0, -0.14, 0, -26], "tail": [-10, 0], "spin": [0, 0, 0]},
	"torque": {"hip": [0.0, -0.1, 0.0], "turn": [6, -28, 0], "chest": [8, -4, 0], "head": [2, 28, 0], "al": "guard", "ar": "guard",
		"fl": [0.05, 0, 0.14, 0, 4], "fr": [-0.07, 0, -0.18, 10, -34], "tail": [-4, 0], "spin": [0, 0, 0]},
	"claude": {"hip": [0.0, -0.12, 0.0], "turn": [10, 24, 0], "chest": [12, 6, 0], "head": [-10, -26, 3], "al": "guard", "ar": "low",
		"fl": [0.06, 0, -0.18, 8, 36], "fr": [-0.05, 0, 0.15, 0, -6], "tail": [0, -8], "spin": [0, 0, 0]},
	"draper": {"hip": [0.0, -0.06, -0.02], "turn": [0, -48, 0], "chest": [-3, -8, 0], "head": [2, 50, -4], "al": "ready", "ar": "scarf",
		"fl": [-0.02, 0, 0.2, 0, 2], "fr": [0.0, 0, -0.2, 0, -72], "tail": [-10, 6], "spin": [0, 0, 0]},
}
## How he rocks while he waits: times a second, and how far.
const BOB := {
	"vig": {"pace": 0.42, "dip": 0.018, "sway": 0.012, "turn": 1.5, "paws": 3.0},
	"blitzo": {"pace": 0.95, "dip": 0.05, "sway": 0.035, "turn": 4.0, "paws": 9.0, "feet": 0.035},
	"torque": {"pace": 0.7, "dip": 0.03, "sway": 0.022, "turn": 2.0, "paws": 3.0},
	"claude": {"pace": 0.85, "dip": 0.028, "sway": 0.026, "turn": 3.0, "paws": 6.0},
	"draper": {"pace": 0.34, "dip": 0.014, "sway": 0.02, "turn": 2.5, "paws": 4.0},
}

static var MOVES := _all()

static func _all() -> Dictionary:
	var out := {"vig": _vig(), "blitzo": _blitzo(), "torque": _torque(), "claude": _claude(), "draper": _draper()}
	var more := _between()
	for id in out:
		out[id].merge(more[id])
	for move in out.draper:                              # whatever hits him, he holds on to the scarf
		if move not in ["down", "rise", "ko", "revive"]:
			for key in out.draper[move].keys:
				key[2].erase("ar")
	return out

## Nearly out: what that does to how he stands, on top of his own stance, and how he breathes in it.
const TIRED := {"hip": [0.0, -0.055, -0.03], "turn": [7, 0, 3], "chest": [13, 0, 4], "head": [9, 0, 7], "tail": [-20, 0], "arms": -12.0, "pace": 0.8, "heave": 5.0}

## What he does between the blows, each his own way (Duff, Dec 30: "add them where needed"; until then all of these were
## one pose of the arms, or nothing at all):
##   call    Scan and Repro: he shows the others what he has seen
##   pour    an item, handed over
##   pass    the baton leaves him; take: it's his
##   fidget  nobody has asked anything of him for a while
static func _between() -> Dictionary:
	return {
	"vig": {
		"call": {"hit": 0.46, "len": 1.2, "keys": [
			[0.22, "o", {"hip": [0, -0.15, -0.06], "turn": [6, -38, 0], "chest": [6, -10, 0], "head": [0, 44, 0], "ar": "across", "tail": [-10, -10]}],
			[0.46, "x", {"hip": [0.01, -0.1, 0.1], "turn": [8, 22, 0], "chest": [2, 14, 0], "head": [-4, -34, 0], "al": "low", "ar": "signal", "fr": [-0.05, 0.0, -0.16, 30, -20], "tail": [6, 16]}],
			[0.86, "s", {"hip": [0.01, -0.1, 0.1], "turn": [8, 24, 0], "chest": [2, 14, 0], "head": [4, -30, 0], "al": "low", "ar": "signal", "fr": [-0.05, 0.0, -0.16, 30, -20], "tail": [2, 12]}],
			[1.2, "s", {}]]},
		"pour": {"hit": 0.5, "len": 1.2, "keys": [
			[0.24, "o", {"hip": [0, -0.1, -0.03], "turn": [2, -30, 0], "chest": [6, -6, 0], "head": [14, 24, 0], "al": "heart", "ar": "heart", "tail": [-6, 0]}],
			[0.5, "b", {"hip": [0, -0.03, 0.06], "turn": [4, 6, 0], "chest": [-2, 4, 0], "head": [-6, -8, 6], "al": "hip", "ar": [74, 10, 40, 6, 0, 10, 0, 4, 0], "tail": [8, 10]}],
			[0.86, "s", {"hip": [0, -0.03, 0.06], "turn": [4, 6, 0], "chest": [-2, 4, 0], "head": [-2, -8, 8], "al": "hip", "ar": [80, 10, 30, 6, 0, 10, 0, 4, 0], "tail": [4, 14]}],
			[1.2, "s", {}]]},
		"pass": {"hit": 0.3, "len": 0.95, "keys": [
			[0.3, "b", {"hip": [-0.02, -0.02, -0.03], "turn": [-2, -44, 0], "chest": [-4, -16, 0], "head": [2, 40, 0], "al": "hip", "ar": [66, 60, 20, 4, 40, 90, 0, 4, 1], "tail": [4, -16]}],
			[0.62, "s", {"hip": [-0.02, -0.02, -0.03], "turn": [-2, -46, 0], "chest": [-4, -18, 0], "head": [16, 36, 0], "al": "hip", "ar": [62, 66, 16, 4, 40, 90, 0, 4, 1], "tail": [4, -20]}],
			[0.95, "s", {}]]},
		"take": {"hit": 0.4, "len": 1.0, "keys": [
			[0.2, "o", {"hip": [0, -0.02, 0], "turn": [0, -10, 0], "chest": [4, 0, 0], "head": [14, 4, 0], "al": [30, 8, 80, 50, 0, 30, 0, 0, 0], "ar": [36, 4, 96, 60, 0, 0, 0, 0, 0], "fl": [0.03, 0, 0.04, 0, 6], "fr": [-0.04, 0, -0.04, 0, -16]}],
			[0.44, "s", {"hip": [0, 0.0, 0], "turn": [0, -6, 0], "chest": [-6, 0, 0], "head": [-6, 0, 0], "al": [36, 4, 96, 60, 0, 0, 0, 0, 0], "ar": [30, 8, 80, 50, 0, 30, 0, 0, 0], "fl": [0.03, 0, 0.04, 0, 6], "fr": [-0.04, 0, -0.04, 0, -16]}],
			[0.64, "o", {"hip": [0, -0.15, 0.1], "turn": [8, -28, 0], "chest": [4, -6, 0], "head": [-6, 32, 0], "tail": [14, 0]}],
			[1.0, "s", {}]]},
		"fidget": {"len": 2.4, "keys": [      # the deadline
			[0.45, "s", {"hip": [-0.02, -0.03, 0], "turn": [0, -14, 0], "chest": [4, -4, 0], "head": [22, 4, 0], "al": [58, 2, 92, 52, 0, 40, 0, 4, 0], "ar": "hip", "tail": [0, 14]}],
			[1.2, "s", {"hip": [-0.02, -0.035, 0], "turn": [0, -14, 0], "chest": [5, -4, 0], "head": [24, 2, 4], "al": [60, 2, 92, 52, 0, 40, 0, 4, 0], "ar": "hip", "tail": [0, -10]}],
			[1.6, "s", {"hip": [0, -0.02, 0], "turn": [0, -16, 0], "chest": [-4, 0, 0], "head": [-6, 34, 0], "al": "low", "ar": "hip", "tail": [0, 8]}],
			[2.4, "s", {}]]},
	},
	"blitzo": {
		"call": {"hit": 0.5, "len": 1.2, "keys": [
			[0.18, "o", {"hip": [0, -0.34, -0.06], "turn": [22, -20, 0], "chest": [14, 0, 0], "head": [-24, 20, 0], "al": "back", "ar": "back", "tail": [-20, 0]}],
			[0.36, "o", {"hip": [0, 0.2, 0.04], "turn": [-4, 0, 0], "chest": [-10, 0, 0], "head": [-4, 0, 0], "al": "wide", "ar": "high", "fl": [0.1, 0.3, 0.1, 40, 10], "fr": [-0.1, 0.26, -0.1, 46, -10], "tail": [-26, 0]}],
			[0.5, "x", {"hip": [0.03, -0.26, 0.2], "turn": [18, 26, 0], "chest": [12, 20, 0], "head": [-16, -44, 0], "al": "back", "ar": "poke", "fl": [0.13, 0, 0.26, 0, 20], "fr": [-0.12, 0.04, -0.2, 40, -10], "tail": [24, 20]}],
			[0.62, "s", {"hip": [0.03, -0.2, 0.2], "turn": [14, 26, 0], "chest": [10, 20, 0], "head": [-12, -44, 0], "al": "back", "ar": [96, -2, 14, 4, 0, 50, 0, 10, 2], "fl": [0.13, 0, 0.26, 0, 20], "fr": [-0.12, 0.04, -0.2, 40, -10], "tail": [10, 26]}],
			[0.74, "x", {"hip": [0.03, -0.25, 0.22], "turn": [18, 26, 0], "chest": [12, 20, 0], "head": [-16, -44, 0], "al": "back", "ar": "poke", "fl": [0.13, 0, 0.26, 0, 20], "fr": [-0.12, 0.04, -0.2, 40, -10], "tail": [16, 10]}],
			[1.2, "s", {}]]},
		"pour": {"hit": 0.5, "len": 1.15, "keys": [
			[0.26, "o", {"hip": [0, -0.3, -0.08], "turn": [18, -44, 6], "chest": [14, -16, 0], "head": [-14, 56, 0], "al": "low", "ar": [-60, 20, 20, 6, 0, -30, 0, 0, 0], "tail": [-14, -20]}],
			[0.5, "x", {"hip": [0.02, -0.06, 0.16], "turn": [2, 20, 0], "chest": [-6, 14, 0], "head": [-14, -30, 0], "al": "back", "ar": [120, 6, 14, 10, 0, -60, 0, 0, 1], "fl": [0.12, 0, 0.24, 0, 16], "fr": [-0.1, 0.06, -0.2, 50, -10], "tail": [20, 24]}],
			[0.78, "s", {"hip": [0.02, -0.1, 0.12], "turn": [4, 16, 0], "chest": [-4, 10, 0], "head": [-10, -24, -10], "al": "hip", "ar": "fist", "tail": [4, -16]}],
			[1.15, "s", {}]]},
		"pass": {"hit": 0.3, "len": 0.95, "keys": [
			[0.14, "o", {"hip": [0, -0.24, 0], "turn": [10, -30, 0], "chest": [8, -20, 0], "head": [-8, 40, 0], "ar": "wild", "tail": [-14, 0]}],
			[0.3, "x", {"hip": [0.04, 0.02, 0.06], "turn": [0, 40, 0], "chest": [-4, 26, 0], "head": [-8, -50, 0], "al": "back", "ar": "whip", "fl": [0.12, 0, 0.1, 0, 20], "fr": [-0.1, 0.1, -0.1, 50, 0], "tail": [10, 30]}],
			[0.6, "s", {"hip": [0.03, -0.06, 0.02], "turn": [4, 30, 0], "chest": [0, 16, 0], "head": [-8, -34, -10], "al": "hip", "ar": "wide", "tail": [0, -20]}],
			[0.95, "s", {}]]},
		"take": {"hit": 0.4, "len": 1.0, "keys": [
			[0.12, "o", {"hip": [0, -0.32, 0], "turn": [16, 0, 0], "chest": [14, 0, 0], "head": [-10, 0, 0], "al": "low", "ar": "low"}],
			[0.32, "o", {"hip": [0, 0.24, 0], "turn": [-4, 0, 0], "chest": [-12, 0, 0], "head": [-10, 0, 0], "al": "v", "ar": "v", "fl": [0.12, 0.32, 0.04, 44, 10], "fr": [-0.12, 0.32, -0.02, 44, -10], "tail": [-20, 0]}],
			[0.5, "i", {"hip": [0, -0.28, 0.02], "turn": [18, 0, 0], "chest": [16, 0, 0], "head": [-12, 0, 0], "al": "fist", "ar": "fist", "tail": [20, 0]}],
			[1.0, "b", {}]]},
		"fidget": {"len": 1.9, "keys": [      # one, two, and out of the way
			[0.2, "x", {"hip": [0.02, -0.14, 0.08], "turn": [12, 14, 0], "chest": [10, 14, 0], "head": [-12, -20, 0], "al": "guard", "ar": "punch", "fl": [0.1, 0, 0.16, 0, 14], "tail": [-4, 14]}],
			[0.4, "x", {"hip": [-0.02, -0.14, 0.1], "turn": [12, -30, 0], "chest": [10, -20, 0], "head": [-12, 44, 0], "al": "punch", "ar": "guard", "fl": [0.1, 0, 0.16, 0, 14], "tail": [-4, -14]}],
			[0.62, "o", {"hip": [0.08, -0.32, -0.04], "turn": [20, 6, -16], "chest": [16, 0, -8], "head": [-14, 0, 10], "al": "shell", "ar": "shell", "tail": [-14, 20]}],
			[0.9, "s", {"hip": [-0.08, -0.32, -0.04], "turn": [20, -20, 16], "chest": [16, 0, 8], "head": [-14, 12, -10], "al": "shell", "ar": "shell", "tail": [-14, -20]}],
			[1.2, "b", {"hip": [0, 0.0, 0], "turn": [2, -10, 0], "chest": [-6, 0, 0], "head": [-10, 10, -8], "al": "fist", "ar": "fist", "tail": [10, 0]}],
			[1.9, "s", {}]]},
	},
	"torque": {
		"call": {"hit": 0.5, "len": 1.25, "keys": [      # he listens first
			[0.26, "o", {"hip": [-0.02, -0.12, -0.02], "turn": [6, -20, 4], "chest": [8, -6, 4], "head": [10, 6, 16], "al": "low", "ar": [104, 32, 128, 4, 0, 40, 0, 6, 1], "tail": [0, -10]}],
			[0.36, "s", {"hip": [-0.02, -0.13, -0.02], "turn": [6, -20, 4], "chest": [8, -6, 4], "head": [12, 4, 18], "al": "low", "ar": [104, 32, 128, 4, 0, 40, 0, 6, 1], "tail": [0, -10]}],
			[0.5, "x", {"hip": [0.01, -0.18, 0.14], "turn": [14, -36, 0], "chest": [8, -16, 0], "head": [-10, 50, 0], "al": "poke", "ar": [104, 32, 128, 4, 0, 40, 0, 6, 1], "fl": [0.05, 0, 0.26, 0, 4], "tail": [10, 0]}],
			[0.9, "s", {"hip": [0.01, -0.18, 0.15], "turn": [14, -36, 0], "chest": [8, -16, 0], "head": [-6, 50, 0], "al": "poke", "ar": [104, 32, 128, 4, 0, 40, 0, 6, 1], "fl": [0.05, 0, 0.26, 0, 4], "tail": [4, 0]}],
			[1.25, "s", {}]]},
		"pour": {"hit": 0.5, "len": 1.15, "keys": [
			[0.24, "o", {"hip": [0, -0.2, -0.08], "turn": [12, 0, 0], "chest": [14, 0, 0], "head": [10, 0, 0], "al": "low", "ar": "low", "fl": [0.07, 0, 0.12, 0, 8], "fr": [-0.07, 0, -0.12, 0, -14]}],
			[0.5, "s", {"hip": [0, -0.2, 0.12], "turn": [18, 0, 0], "chest": [10, 0, 0], "head": [-16, 0, 0], "al": [54, 6, 30, 16, 30, 0, 0, 0, 1], "ar": [54, 6, 30, 16, 30, 0, 0, 0, 1], "fl": [0.07, 0, 0.3, 0, 8], "fr": [-0.07, 0, -0.14, 16, -14], "tail": [12, 0]}],
			[0.82, "s", {"hip": [0, -0.16, 0.06], "turn": [12, 0, 0], "chest": [6, 0, 0], "head": [8, 0, 0], "al": [50, 10, 30, 16, 30, 0, 0, 0, 1], "ar": "low", "fl": [0.07, 0, 0.3, 0, 8], "fr": [-0.07, 0, -0.14, 0, -14]}],
			[1.15, "s", {}]]},
		"pass": {"hit": 0.3, "len": 0.95, "keys": [
			[0.14, "o", {"hip": [0, -0.16, -0.05], "turn": [6, -40, 0], "chest": [8, -10, 0], "head": [0, 40, 0], "al": "cock"}],
			[0.3, "x", {"hip": [-0.02, -0.12, 0.08], "turn": [8, -62, 0], "chest": [4, -14, 0], "head": [-2, 44, 0], "al": [80, 20, 14, 4, 0, 66, 0, 6, 0], "ar": "low", "tail": [8, 0]}],
			[0.62, "s", {"hip": [-0.02, -0.11, 0.07], "turn": [8, -60, 0], "chest": [4, -14, 0], "head": [10, 44, 0], "al": [78, 20, 18, 4, 0, 66, 0, 6, 0], "ar": "low", "tail": [2, 0]}],
			[0.95, "s", {}]]},
		"take": {"hit": 0.34, "len": 1.0, "keys": [
			[0.16, "o", {"hip": [0, -0.06, -0.02], "turn": [-4, -10, 0], "chest": [-10, 0, 0], "head": [-2, 10, 0], "al": [60, 60, 60, 4, 0, 60, 0, 6, 0], "ar": [60, 60, 60, 4, 0, 60, 0, 6, 0], "tail": [-10, 0]}],
			[0.32, "x", {"hip": [0, -0.2, 0.04], "turn": [12, -10, 0], "chest": [14, 0, 0], "head": [-8, 10, 0], "al": [58, 0, 84, 40, 0, 60, 0, 8, 0], "ar": [58, 0, 84, 40, 0, 60, 0, 8, 0], "tail": [14, 0]}],
			[0.6, "s", {"hip": [0, -0.2, 0.05], "turn": [10, -20, 0], "chest": [12, -2, 0], "head": [-4, 22, 0], "al": "guard", "ar": "guard"}],
			[1.0, "s", {}]]},
		"fidget": {"len": 2.4, "keys": [      # the neck, both sides, and the shoulders
			[0.4, "s", {"hip": [0.01, -0.07, 0], "turn": [2, -20, 0], "chest": [2, 0, -4], "head": [0, 18, -24], "al": "low", "ar": "low", "tail": [0, 10]}],
			[0.7, "s", {"hip": [0.01, -0.07, 0], "turn": [2, -20, 0], "chest": [2, 0, -4], "head": [2, 18, -28], "al": "low", "ar": "low", "tail": [0, 10]}],
			[1.15, "s", {"hip": [-0.01, -0.07, 0], "turn": [2, -20, 0], "chest": [2, 0, 4], "head": [0, 18, 24], "al": "low", "ar": "low", "tail": [0, -10]}],
			[1.4, "s", {"hip": [-0.01, -0.07, 0], "turn": [2, -20, 0], "chest": [2, 0, 4], "head": [2, 18, 28], "al": "low", "ar": "low", "tail": [0, -10]}],
			[1.75, "o", {"hip": [0, -0.03, 0], "turn": [-2, -24, 0], "chest": [-10, 0, 0], "head": [-4, 24, 0], "al": [10, 40, 110, 10, 0, 40, 0, 10, 0], "ar": [10, 40, 110, 10, 0, 40, 0, 10, 0], "tail": [6, 0]}],
			[2.4, "s", {}]]},
	},
	"claude": {
		"call": {"hit": 0.5, "len": 1.2, "keys": [
			[0.16, "o", {"hip": [0, -0.16, -0.03], "turn": [12, 10, 0], "chest": [14, 0, 0], "head": [16, -8, 0], "al": "keys", "ar": "keys"}],
			[0.26, "x", {"hip": [0, -0.17, -0.03], "turn": [12, 10, 0], "chest": [16, 0, 0], "head": [18, -8, 0], "al": [34, 10, 58, 26, -8, 80, 14, 0, 0], "ar": "keys"}],
			[0.36, "x", {"hip": [0, -0.17, -0.03], "turn": [12, 10, 0], "chest": [16, 0, 0], "head": [18, -8, 0], "al": "keys", "ar": [34, 10, 58, 26, -8, 80, 14, 0, 0]}],
			[0.5, "x", {"hip": [-0.02, -0.12, 0.12], "turn": [10, -30, 0], "chest": [6, -18, 0], "head": [-12, 44, -6], "al": "poke", "ar": "hip", "tail": [8, -20]}],
			[0.86, "s", {"hip": [-0.02, -0.11, 0.12], "turn": [10, -30, 0], "chest": [6, -18, 0], "head": [-8, 40, -10], "al": [90, 0, 10, 4, 0, 50, 0, 10, 2], "ar": "hip", "tail": [2, -26]}],
			[1.2, "s", {}]]},
		"pour": {"hit": 0.5, "len": 1.2, "keys": [
			[0.24, "o", {"hip": [0, -0.06, -0.03], "turn": [-4, 14, 0], "chest": [-12, 0, 0], "head": [-16, -10, 0], "al": [92, 14, 116, 30, 0, 20, 0, 4, 0], "ar": "hip", "tail": [-10, 0]}],      # one sip
			[0.5, "b", {"hip": [-0.01, -0.12, 0.1], "turn": [10, -16, 0], "chest": [6, -12, 0], "head": [-10, 24, 0], "al": [76, 8, 20, 4, 0, 10, 0, 4, 0], "ar": "hip", "tail": [10, -14]}],
			[0.84, "s", {"hip": [-0.01, -0.12, 0.1], "turn": [10, -16, 0], "chest": [6, -12, 0], "head": [-6, 24, -8], "al": [72, 8, 26, 4, 0, 10, 0, 4, 0], "ar": "hip", "tail": [2, -20]}],
			[1.2, "s", {}]]},
		"pass": {"hit": 0.3, "len": 0.95, "keys": [
			[0.14, "o", {"hip": [0, -0.06, 0], "turn": [0, 20, 0], "chest": [-6, 0, 0], "head": [0, -20, 0], "al": "high"}],
			[0.3, "x", {"hip": [-0.03, -0.24, 0.04], "turn": [20, -20, 0], "chest": [14, -10, 0], "head": [-16, 30, 0], "al": [40, 30, 6, 4, 0, 90, 0, 0, 1], "ar": "back", "tail": [16, -10]}],
			[0.6, "s", {"hip": [-0.02, -0.1, 0.02], "turn": [6, -10, 0], "chest": [4, -4, 0], "head": [-8, 26, -8], "al": "wide", "ar": "low", "tail": [0, -20]}],
			[0.95, "s", {}]]},
		"take": {"hit": 0.4, "len": 1.0, "keys": [
			[0.2, "o", {"hip": [0, -0.08, 0], "turn": [6, 6, 0], "chest": [10, 0, 0], "head": [10, -6, 0], "al": [60, 4, 70, 50, 20, 0, 0, 0, 1], "ar": [60, 4, 70, 50, 20, 0, 0, 0, 1]}],
			[0.4, "x", {"hip": [0, -0.03, 0.03], "turn": [2, 6, 0], "chest": [-8, 0, 0], "head": [-8, -6, 0], "al": [84, 10, 10, 40, 60, 90, 0, 0, 1], "ar": [84, 10, 10, 40, 60, 90, 0, 0, 1], "tail": [10, 0]}],      # knuckles
			[0.64, "o", {"hip": [0, -0.2, 0.04], "turn": [14, 26, 0], "chest": [14, 6, 0], "head": [-12, -26, 0]}],
			[1.0, "s", {}]]},
		"fidget": {"len": 2.2, "keys": [      # did that light just change?
			[0.3, "o", {"hip": [0, -0.06, -0.02], "turn": [2, 30, 0], "chest": [0, 16, 0], "head": [-4, 40, 0], "al": "low", "ar": "low", "tail": [0, 16]}],
			[0.8, "s", {"hip": [0, -0.06, -0.02], "turn": [2, 32, 0], "chest": [0, 18, 0], "head": [-2, 44, 10], "al": "low", "ar": "low", "tail": [0, 10]}],
			[1.1, "o", {"hip": [0, -0.08, 0], "turn": [6, 10, 0], "chest": [6, 0, 0], "head": [10, -6, 0], "al": "low", "ar": "brow", "tail": [0, -10]}],
			[1.55, "s", {"hip": [0, -0.08, 0], "turn": [6, 10, 0], "chest": [6, 0, 0], "head": [12, 6, 0], "al": "low", "ar": [82, 30, 112, 60, 10, 0, 0, 6, 0], "tail": [0, -10]}],
			[2.2, "s", {}]]},
	},
	"draper": {
		"call": {"hit": 0.46, "len": 1.25, "keys": [      # he sizes it up
			[0.24, "o", {"hip": [0, -0.02, -0.05], "turn": [-4, -40, 0], "chest": [-6, -6, 0], "head": [-4, 44, 14], "al": [84, 10, 40, 4, 0, 90, 0, 8, 2], "tail": [-6, 10]}],
			[0.46, "s", {"hip": [0.01, -0.05, 0.06], "turn": [4, -44, 0], "chest": [0, -10, 0], "head": [-2, 52, -12], "al": [92, 2, 4, 4, 0, 90, 0, 8, 2], "tail": [8, 16]}],
			[0.88, "s", {"hip": [0.01, -0.04, 0.05], "turn": [2, -44, 0], "chest": [-2, -10, 0], "head": [-6, 52, -16], "al": [92, 4, 4, 4, 0, 0, 0, 8, 2], "tail": [2, 6]}],
			[1.25, "s", {}]]},
		"pour": {"hit": 0.5, "len": 1.2, "keys": [
			[0.24, "o", {"hip": [0, -0.02, -0.05], "turn": [-4, -30, 0], "chest": [-8, 0, 0], "head": [-6, 30, 0], "al": [60, 74, 40, 0, 0, 0, 0, 4, 1], "tail": [-10, 0]}],
			[0.5, "b", {"hip": [0.02, -0.1, 0.08], "turn": [16, -34, 0], "chest": [12, -6, 0], "head": [4, 40, 0], "al": [66, 14, 30, 8, 30, 0, 0, 4, 1], "fr": [0.0, 0.0, -0.3, 30, -60], "tail": [16, 10]}],
			[0.84, "s", {"hip": [0.02, -0.1, 0.08], "turn": [18, -34, 0], "chest": [14, -6, 0], "head": [10, 40, 0], "al": [66, 18, 26, 8, 30, 0, 0, 4, 1], "fr": [0.0, 0.0, -0.3, 30, -60], "tail": [8, 14]}],
			[1.2, "s", {}]]},
		"pass": {"hit": 0.3, "len": 0.95, "keys": [
			[0.3, "o", {"hip": [0, -0.16, -0.08], "turn": [26, -40, 0], "chest": [16, -8, 0], "head": [14, 34, 0], "al": [40, 80, 10, 0, 40, 90, 0, 4, 1], "fl": [-0.02, 0, 0.26, -14, 2], "tail": [24, 0]}],      # after you
			[0.62, "s", {"hip": [0, -0.16, -0.08], "turn": [28, -40, 0], "chest": [18, -8, 0], "head": [16, 34, 0], "al": [34, 86, 8, 0, 40, 90, 0, 4, 1], "fl": [-0.02, 0, 0.26, -14, 2], "tail": [18, 8]}],
			[0.95, "s", {}]]},
		"take": {"hit": 0.4, "len": 1.0, "keys": [
			[0.2, "o", {"hip": [0, -0.08, 0], "turn": [2, -30, 0], "chest": [4, 10, 0], "head": [10, 20, 0], "al": "across", "tail": [-10, 0]}],
			[0.4, "x", {"hip": [0, -0.0, 0.02], "turn": [-4, -56, 0], "chest": [-8, -14, 0], "head": [-8, 60, -6], "al": "whip", "tail": [10, 20]}],
			[1.0, "s", {}]]},
		"fidget": {"len": 2.3, "keys": [      # the scarf goes back where it belongs
			[0.4, "s", {"hip": [0, -0.03, 0], "turn": [0, -40, 0], "chest": [2, 6, 0], "head": [16, 24, 0], "al": [58, -8, 96, 60, 0, 40, 0, 4, 0], "tail": [0, 10]}],
			[0.75, "x", {"hip": [0, -0.0, -0.02], "turn": [-4, -46, 0], "chest": [-8, -10, 0], "head": [-10, 50, -8], "al": [120, 60, 60, 10, 0, 40, 0, 8, 1], "tail": [0, -20]}],
			[1.5, "s", {"hip": [0, -0.01, -0.02], "turn": [-4, -46, 0], "chest": [-8, -10, 0], "head": [-12, 30, -8], "al": "hip", "tail": [0, 14]}],
			[2.3, "s", {}]]},
	}}

## Home again: off the last blow, a hop back with the paws clear of the floor, and into the stance. `at` is when he
## pushes off, `extra` what the keys keep (a finished turn).
static func _home(keys: Array, at: float, extra := {}) -> Array:
	var push := {"hip": [0, -0.2, 0.06], "chest": [12, 0, 0]}
	var air := {"hip": [0, 0.0, -0.08], "turn": [14, -10, 0], "chest": [8, 0, 0], "fl": [0.04, 0.17, 0.12, 24, 4], "fr": [-0.05, 0.15, -0.06, 28, -14], "tail": [-26, 0]}
	var land := {"hip": [0, -0.23, 0.0], "chest": [14, 0, 0], "tail": [12, 0]}
	var stand := {}
	for d in [push, air, land, stand]:
		d.merge(extra)
	return keys + [[at, "s", push], [at + 0.13, "o", air], [at + 0.29, "s", land], [at + 0.52, "s", stand]]

static func _move(hit: float, go: Array, hop: float, back: float, keys: Array, more := {}) -> Dictionary:
	var spin: Dictionary = {"spin": more.spin} if more.has("spin") else {}
	var m := {"hit": hit, "go": go, "hop": hop, "back": [back, back + 0.28], "len": back + 0.52, "keys": _home(keys, back, spin)}
	m.merge(more)
	return m

## The moves nobody chooses, much the same for all five, in each one's own manner. `s` is which side he gives on.
static func _taken(s: float, al, ar, limp := {}) -> Dictionary:
	return {
		"hit": {"len": 0.62, "keys": [
			[0.07, "x", {"hip": [-0.03 * s, -0.12, -0.12], "turn": [-12, 22 * s, 8 * s], "chest": [-16, 18 * s, 6 * s], "head": [-16, -8 * s, 14 * s], "al": al, "ar": ar, "tail": [-24, 0]}],
			[0.24, "s", {"hip": [-0.02 * s, -0.17, -0.09], "turn": [8, 8 * s, 0], "chest": [16, 6 * s, 0], "head": [10, 0, 4 * s], "al": "low", "ar": "low", "tail": [10, 0]}],
			[0.62, "s", {}]]},
		"stagger": {"len": 0.98, "keys": [
			[0.07, "x", {"hip": [-0.05 * s, -0.04, -0.18], "turn": [-24, 34 * s, 12 * s], "chest": [-24, 26 * s, 8 * s], "head": [-22, -10 * s, 18 * s], "al": "flail", "ar": "flail", "fl": [0.06, 0.2, 0.3, -30, 10], "tail": [-34, 0]}],
			[0.26, "s", {"hip": [0.04 * s, -0.16, -0.24], "turn": [-10, 16 * s, -10 * s], "chest": [-8, 10 * s, -8 * s], "head": [6, 0, -10 * s], "al": "wide", "ar": "flail", "fl": [0.08, 0, -0.1, 0, 10], "fr": [-0.12, 0.14, -0.2, -10, -20], "tail": [14, 0]}],
			[0.44, "s", {"hip": [0, -0.24, -0.16], "turn": [22, 6 * s, 0], "chest": [26, 0, 0], "head": [16, 0, 0], "al": "low", "ar": "limp", "fl": [0.08, 0, 0.02, 0, 10], "fr": [-0.12, 0, -0.36, 14, -24], "tail": [18, 0]}],
			[0.68, "s", {"hip": [0, -0.15, -0.04], "turn": [10, 0, 0], "chest": [12, 0, 0], "head": [-4, 14 * s, 0], "fr": [-0.09, 0, -0.26, 6, -28]}],
			[0.98, "s", {}]]},
		"down": {"len": 0.62, "keys": [
			[0.12, "o", {"hip": [0, -0.1, -0.2], "turn": [-30, 10 * s, 0], "chest": [-18, 8 * s, 0], "head": [-10, 0, 0], "al": "flail", "ar": "flail", "fl": [0.08, 0.22, 0.42, -34, 8], "fr": [-0.08, 0.12, 0.3, -24, -8], "tail": [-30, 0]}],
			[0.3, "i", {"hip": [0, -0.62, -0.26], "turn": [-26, 6 * s, 0], "chest": [-4, 0, 0], "head": [10, 0, 0], "al": "prop", "ar": "prop", "fl": [0.1, 0.08, 0.3, -24, 14], "fr": [-0.08, 0.02, 0.14, -8, -10], "tail": [-46, 30 * s]}],
			[0.4, "o", {"hip": [0, -0.57, -0.26], "turn": [-16, 6 * s, 0], "chest": [8, 0, 4 * s], "head": [24, 0, 8 * s], "al": "prop", "ar": "limp", "fl": [0.1, 0, 0.3, -12, 14], "fr": [-0.08, 0, 0.14, 0, -10], "tail": [-44, 34 * s]}],
			[0.62, "s", {"hip": [0, -0.61, -0.26], "turn": [-12, 6 * s, 0], "chest": [16, 0, 6 * s], "head": [26, 0, 12 * s], "al": "prop", "ar": "limp", "fl": [0.1, 0, 0.3, -12, 14], "fr": [-0.08, 0, 0.14, 0, -10], "tail": [-44, 34 * s]}]]},
		"rise": {"len": 0.66, "keys": [
			[0.16, "s", {"hip": [0, -0.48, -0.06], "turn": [34, 0, 0], "chest": [24, 0, 0], "head": [-14, 0, 0], "al": "floor", "ar": "low", "fl": [0.08, 0, 0.14, 0, 10], "fr": [-0.08, 0, -0.06, 30, -10], "tail": [-20, 0]}],
			[0.38, "s", {"hip": [0, -0.22, 0.02], "turn": [18, 0, 0], "chest": [16, 0, 0], "head": [-12, 0, 0], "al": "low", "ar": "low", "tail": [6, 0]}],
			[0.66, "b", {}]]},
	}.merged(limp, true)

## Out cold, on his side: `s` 1 falls to his right, -1 to his left. `slow` is how long he takes over it, `tuck` how far
## his knees come up, and the arms are where they end.
static func _ko(s: float, slow: float, tuck: float, al, ar) -> Dictionary:
	var lie := func(drop: float, roll: float, chest: float, head: float) -> Dictionary:
		var p := {"hip": [-drop * s, -0.13, 0.0], "turn": [12, 0, 0], "chest": [16, 0, chest * s], "head": [14, 0, head * s], "al": al, "ar": ar,
			"tail": [4, 14], "spin": [0, 0, roll * s]}
		p.fl = [-(drop + 0.04 * s) * s, 0.06 + tuck, 0.1 + tuck, 40, 0]
		p.fr = [-(drop - 0.04 * s) * s, 0.02 + tuck * 0.6, tuck * 0.4 - 0.04, 40, 0]
		return p
	return {"len": 0.98 * slow, "keys": [
		[0.1, "x", {"hip": [0, -0.02, -0.16], "turn": [-20, 20 * s, 0], "chest": [-24, 16 * s, 0], "head": [-26, 0, 12 * s], "al": "flail", "ar": "flail", "tail": [-30, 0]}],
		[0.36 * slow, "s", {"hip": [-0.04 * s, -0.2, -0.05], "turn": [6, 0, 10 * s], "chest": [4, 10 * s, 12 * s], "head": [14, 0, 20 * s], "al": "limp", "ar": "limp", "fl": [0.04, 0.02, 0.05, 20, 6], "fr": [-0.05, 0, -0.1, 0, -20], "spin": [0, 0, 14 * s]}],
		[0.62 * slow, "i", lie.call(0.68, 88.0, -4.0, -6.0)],
		[0.72 * slow, "o", lie.call(0.62, 84.0, 4.0, 6.0)],
		[0.98 * slow, "s", lie.call(0.7, 88.0, -2.0, -8.0)]]}

## Down on one knee, not on his back: `lean` is the arm that holds him up.
static func _kneel(lean: String, bow: float) -> Dictionary:
	var held := {"hip": [0, -0.42, 0.02], "turn": [16, 0, 0], "chest": [bow, 0, 0], "head": [bow * 0.8, 0, 6], "fl": [0.07, 0, 0.26, 0, 8], "fr": [-0.08, 0.04, -0.3, 62, -6], "tail": [-34, 14]}
	held.al = [40, 10, 60, 40, 10, 60, 0, 0, 0] if lean == "ar" else "floor"
	held.ar = [40, 10, 60, 40, 10, 60, 0, 0, 0] if lean == "al" else "floor"
	var drop: Dictionary = held.duplicate()
	drop.hip = [0, -0.48, 0.03]
	drop.chest = [bow + 12, 0, 0]
	return {"len": 0.66, "keys": [
		[0.12, "o", {"hip": [0, -0.12, -0.14], "turn": [-18, 0, 0], "chest": [-16, 0, 0], "head": [-14, 0, 8], "al": "wide", "ar": "wide", "fl": [0.05, 0.1, 0.24, -20, 8], "tail": [-24, 0]}],
		[0.34, "i", drop], [0.66, "s", held]]}

## Up off the floor when somebody brings him back; `flourish` is what he makes of it.
static func _revive(flourish: Array) -> Dictionary:
	var keys := [
		[0.22, "s", {"hip": [-0.3, -0.4, 0.0], "turn": [30, 0, 0], "chest": [20, 0, 0], "head": [-8, 0, 0], "al": "floor", "ar": "floor", "fl": [-0.26, 0.1, 0.1, 20, 0], "fr": [-0.24, 0.06, -0.1, 20, 0], "spin": [0, 0, 34]}],
		[0.44, "s", {"hip": [0, -0.36, 0.04], "turn": [30, 0, 0], "chest": [20, 0, 0], "head": [-16, 0, 0], "al": "low", "ar": "low", "tail": [10, 0]}]]
	keys.append_array(flourish)
	keys.append([1.36, "s", {}])
	return {"len": 1.36, "keys": keys}

# ---------------------------------------------------------------- Vig: one clean line

static func _vig() -> Dictionary:
	var m := _taken(-1.0, "ready", "flail")
	m.down = _kneel("ar", 14.0)
	m.ko = _ko(1.0, 1.15, 0.12, [58, 0, 44, 24, 20, 40, 0, 0, 0], [98, 0, 24, 10, 20, 40, 0, 0, 1])
	# A straight cross behind a long step.
	m.attack = _move(0.42, [0.15, 0.34], 0.14, 0.7, [
		[0.15, "o", {"hip": [-0.02, -0.21, -0.13], "turn": [8, -46, 0], "chest": [8, -26, 0], "head": [-8, 62, 0], "al": "ready", "ar": "cock", "tail": [-14, -14]}],
		[0.29, "s", {"hip": [0, -0.02, 0.1], "turn": [16, -34, 0], "chest": [8, -24, 0], "head": [-12, 52, 0], "al": "ready", "ar": "cock", "fl": [0.03, 0.17, 0.4, -24, 4], "fr": [-0.06, 0.08, -0.34, 46, -20], "tail": [-20, 0]}],
		[0.36, "s", {"hip": [0.01, -0.16, 0.14], "turn": [12, -14, 0], "chest": [8, -10, 0], "head": [-8, 22, 0], "al": "guard", "ar": [40, 6, 60, 8, 0, 66, 0, 8, 0], "fl": [0.04, 0, 0.34, 0, 6], "fr": [-0.06, 0.03, -0.3, 34, -20]}],
		[0.42, "x", {"hip": [0.03, -0.19, 0.25], "turn": [12, 34, 0], "chest": [10, 28, 0], "head": [-8, -56, 0], "al": "low", "ar": "punch", "fl": [0.04, 0, 0.34, 0, 6], "fr": [-0.06, 0.05, -0.28, 48, -6], "tail": [-10, 16]}],
		[0.58, "s", {"hip": [0.04, -0.21, 0.27], "turn": [14, 38, 0], "chest": [12, 32, 0], "head": [-8, -62, 0], "al": "low", "ar": "punch", "fl": [0.04, 0, 0.34, 0, 6], "fr": [-0.06, 0.05, -0.28, 48, -6], "tail": [6, 20]}],
	], {"trail": [["hand_r", 0.33, 0.47]]})
	# The front paw parries, the back one goes through as an open palm.
	m.skill = _move(0.56, [0.2, 0.38], 0.12, 0.86, [
		[0.2, "o", {"hip": [0, -0.28, -0.14], "turn": [6, -56, 0], "chest": [6, -30, 0], "head": [-6, 74, 0], "al": "whip", "ar": [-30, 20, 100, 14, 40, 90, 0, 0, 1], "fl": [0.05, 0, 0.2, 0, 10], "tail": [-16, -20]}],
		[0.32, "s", {"hip": [0, -0.06, 0.08], "turn": [14, -40, 0], "chest": [6, -26, 0], "head": [-10, 58, 0], "al": "across", "ar": [-30, 20, 100, 14, 40, 90, 0, 0, 1], "fl": [0.04, 0.15, 0.42, -24, 6], "fr": [-0.06, 0.07, -0.34, 46, -20]}],
		[0.46, "s", {"hip": [0, -0.26, 0.12], "turn": [10, -30, 0], "chest": [8, -22, 0], "head": [-8, 46, 0], "al": "cross", "ar": [-20, 16, 104, 14, 50, 90, 0, 0, 1], "fl": [0.05, 0, 0.4, 0, 8], "fr": [-0.06, 0, -0.32, 20, -30]}],
		[0.56, "x", {"hip": [0.02, -0.3, 0.32], "turn": [14, 32, 0], "chest": [10, 26, 0], "head": [-10, -52, 0], "al": "back", "ar": "palm", "fl": [0.05, 0, 0.4, 0, 8], "fr": [-0.06, 0.05, -0.34, 50, -10], "tail": [-16, 18]}],
		[0.76, "s", {"hip": [0.02, -0.31, 0.35], "turn": [16, 36, 0], "chest": [10, 30, 0], "head": [-10, -58, 0], "al": "back", "ar": "palm", "fl": [0.05, 0, 0.4, 0, 8], "fr": [-0.06, 0.05, -0.34, 50, -10], "tail": [4, 22]}],
	], {"trail": [["hand_l", 0.2, 0.36], ["hand_r", 0.46, 0.6]]})
	# Down to the floor and up through it: the uppercut takes him off his feet.
	m.smash = _move(0.62, [0.18, 0.38], 0.16, 1.08, [
		[0.18, "o", {"hip": [0, -0.24, -0.1], "turn": [10, -36, 0], "chest": [10, -20, 0], "head": [-10, 46, 0], "ar": "cock", "tail": [-14, -14]}],
		[0.3, "s", {"hip": [0, -0.06, 0.08], "turn": [16, -36, 0], "chest": [10, -20, 0], "head": [-14, 48, 0], "al": "guard", "ar": "cock", "fl": [0.05, 0.17, 0.38, -22, 6], "fr": [-0.06, 0.08, -0.3, 44, -20]}],
		[0.5, "s", {"hip": [-0.03, -0.42, 0.12], "turn": [28, -44, 6], "chest": [18, -24, 0], "head": [-30, 58, 0], "al": "guard", "ar": "dip", "fl": [0.07, 0, 0.32, 0, 10], "fr": [-0.09, 0.03, -0.2, 34, -26], "tail": [-30, -10]}],
		[0.62, "x", {"hip": [0.02, 0.3, 0.26], "turn": [-6, 32, 0], "chest": [-10, 26, -6], "head": [-14, -44, 0], "al": "low", "ar": "upper", "fl": [0.03, 0.3, 0.22, 50, 6], "fr": [-0.05, 0.42, 0.24, 40, -4], "tail": [40, 0]}],
		[0.76, "o", {"hip": [0.02, 0.44, 0.24], "turn": [-10, 44, 0], "chest": [-14, 34, -8], "head": [-18, -58, 0], "al": "back", "ar": "high", "fl": [0.03, 0.42, 0.14, 60, 6], "fr": [-0.05, 0.58, 0.2, 50, -4], "tail": [30, 12]}],
		[0.96, "i", {"hip": [0, -0.26, 0.12], "turn": [14, 10, 0], "chest": [10, 6, 0], "head": [-8, -10, 0], "al": "low", "ar": "low", "fl": [0.05, 0, 0.2, 0, 8], "fr": [-0.07, 0, -0.1, 10, -20], "tail": [-20, 0]}],
	], {"trail": [["hand_r", 0.5, 0.78]]})
	# He conducts it: the arms gather, rise, and cut down, and the whole room gets it.
	m.all = _move(0.66, [0.3, 0.5], 0.22, 1.06, [
		[0.18, "o", {"hip": [0, -0.16, -0.08], "turn": [10, 0, 0], "chest": [10, 0, 0], "head": [6, 0, 0], "al": "cross", "ar": "cross", "fr": [-0.05, 0, -0.1, 0, -20], "tail": [-10, 0]}],
		[0.3, "s", {"hip": [0, 0.02, -0.02], "turn": [-6, 0, 0], "chest": [-12, 0, 0], "head": [-12, 0, 0], "al": "wide", "ar": "wide", "fl": [0.04, 0, 0.1, 20, 6], "fr": [-0.05, 0, -0.1, 30, -14]}],
		[0.46, "s", {"hip": [0, 0.03, 0.04], "turn": [-8, 0, 0], "chest": [-16, 0, 0], "head": [-10, 0, 0], "al": "high", "ar": "high", "fl": [0.03, 0.2, 0.2, 10, 6], "fr": [-0.04, 0.12, -0.2, 40, -6], "tail": [-24, 0]}],
		[0.66, "x", {"hip": [0, -0.3, 0.16], "turn": [26, 0, 0], "chest": [22, 0, 0], "head": [-28, 0, 0], "al": "signal", "ar": "signal", "fl": [0.07, 0, 0.32, 0, 10], "fr": [-0.08, 0, -0.26, 30, -20], "tail": [34, 0]}],
		[0.94, "s", {"hip": [0, -0.32, 0.17], "turn": [26, 0, 0], "chest": [22, 0, 0], "head": [-28, 0, 0], "al": [92, 52, 4, 2, 0, 80, 0, 6, 1], "ar": [92, 52, 4, 2, 0, 80, 0, 6, 1], "fl": [0.07, 0, 0.32, 0, 10], "fr": [-0.08, 0, -0.26, 30, -20], "tail": [10, 0]}],
	], {"reach": 0.55, "trail": [["hand_l", 0.5, 0.72], ["hand_r", 0.5, 0.72]]})
	# Two paws together, then lifted: it's given.
	m.help = {"hit": 0.5, "len": 1.25, "keys": [
		[0.24, "o", {"hip": [0, -0.15, 0], "turn": [12, -4, 0], "chest": [14, 0, 0], "head": [14, 4, 0], "al": "cross", "ar": "cross", "tail": [-8, 0]}],
		[0.5, "b", {"hip": [0, 0.015, 0.04], "turn": [-4, -8, 0], "chest": [-12, 0, 0], "head": [-10, 8, 0], "al": [104, 24, 20, 6, 30, -60, 0, 8, 1], "ar": [104, 24, 20, 6, 30, -60, 0, 8, 1], "fr": [-0.05, 0, -0.15, 34, -20], "tail": [12, 0]}],
		[0.84, "s", {"hip": [0, 0.0, 0.03], "turn": [-4, -8, 0], "chest": [-10, 0, 0], "head": [-8, 8, 0], "al": [96, 40, 20, 0, 30, -60, 0, 6, 1], "ar": [96, 40, 20, 0, 30, -60, 0, 6, 1], "fr": [-0.05, 0, -0.15, 30, -20]}],
		[1.25, "s", {}]]}
	m.guard = {"len": 0.34, "keys": [
		[0.16, "o", {"hip": [0, -0.24, -0.1], "turn": [8, -40, 0], "chest": [10, -16, 0], "head": [2, 50, 0], "al": [70, 4, 60, 40, 40, 96, 0, 8, 1], "ar": [50, 6, 84, 44, 40, 96, 0, 8, 1], "fl": [0.05, 0, 0.24, 0, 6], "fr": [-0.08, 0, -0.26, 0, -40], "tail": [-10, 0]}],
		[0.34, "s", {"hip": [0, -0.2, -0.08], "turn": [6, -36, 0], "chest": [8, -14, 0], "head": [2, 46, 0], "al": [66, 4, 60, 38, 40, 96, 0, 8, 1], "ar": [46, 6, 84, 42, 40, 96, 0, 8, 1], "fl": [0.05, 0, 0.24, 0, 6], "fr": [-0.08, 0, -0.26, 0, -40]}]]}
	m.block = _block(m.guard, 0.0)
	m.revive = _revive([[0.7, "b", {"hip": [0, 0.0, 0.02], "turn": [-4, -6, 0], "chest": [-10, 0, 0], "head": [-6, 6, 0], "al": "low", "ar": "salute", "tail": [8, 0]}],
		[1.05, "s", {"hip": [0, 0.0, 0.02], "turn": [-4, -6, 0], "chest": [-8, 0, 0], "head": [4, 6, 0], "al": "low", "ar": "salute"}]])
	# He straightens his cuffs, folds his arms and nods. That's all anybody gets.
	m.win = {"len": 3.3, "loop": 1.3, "keys": [
		[0.3, "s", {"hip": [0, -0.02, 0], "turn": [0, 0, 0], "chest": [4, 0, 0], "head": [16, 0, 0], "al": [30, 8, 80, 50, 0, 30, 0, 0, 0], "ar": [36, 4, 96, 60, 0, 0, 0, 0, 0], "fl": [0.03, 0, 0, 0, 10], "fr": [-0.03, 0, 0, 0, -10], "tail": [0, 0]}],
		[0.8, "s", {"hip": [0.02, -0.02, 0], "turn": [0, 6, 0], "chest": [4, 4, 0], "head": [16, -4, 0], "al": [36, 4, 96, 60, 0, 0, 0, 0, 0], "ar": [30, 8, 80, 50, 0, 30, 0, 0, 0], "fl": [0.03, 0, 0, 0, 10], "fr": [-0.03, 0, 0, 0, -10], "tail": [0, 0]}],
		[1.3, "b", {"hip": [0, 0, 0], "turn": [-3, 0, 0], "chest": [-8, 0, 0], "head": [-6, 0, 0], "al": [51, -1, 117, 81, 30, -22, 1, 0, 0], "ar": [43, 2, 65, 80, 117, -27, -5, 0, 0], "fl": [0.06, 0, 0, 0, 12], "fr": [-0.06, 0, 0, 0, -12], "tail": [0, 14]}],
		[2.0, "s", {"hip": [0, -0.012, 0], "turn": [-3, 0, 0], "chest": [-6, 0, 0], "head": [-8, 0, 0], "al": [51, -1, 117, 81, 30, -22, 1, 0, 0], "ar": [43, 2, 65, 80, 117, -27, -5, 0, 0], "fl": [0.06, 0, 0, 0, 12], "fr": [-0.06, 0, 0, 0, -12], "tail": [0, -14]}],
		[2.3, "s", {"hip": [0, -0.01, 0], "turn": [-3, 0, 0], "chest": [-4, 0, 0], "head": [12, 0, 0], "al": [51, -1, 117, 81, 30, -22, 1, 0, 0], "ar": [43, 2, 65, 80, 117, -27, -5, 0, 0], "fl": [0.06, 0, 0, 0, 12], "fr": [-0.06, 0, 0, 0, -12], "tail": [0, -4]}],
		[3.3, "s", {"hip": [0, 0, 0], "turn": [-3, 0, 0], "chest": [-8, 0, 0], "head": [-6, 0, 0], "al": [51, -1, 117, 81, 30, -22, 1, 0, 0], "ar": [43, 2, 65, 80, 117, -27, -5, 0, 0], "fl": [0.06, 0, 0, 0, 12], "fr": [-0.06, 0, 0, 0, -12], "tail": [0, 14]}]]}
	return m

## A blow taken on his guard: it shoves him, the guard gives and closes again.
static func _block(guard: Dictionary, twist: float) -> Dictionary:
	var held: Dictionary = guard.keys[-1][2]
	var give: Dictionary = held.duplicate(true)
	give.hip = [held.hip[0], held.hip[1] - 0.09, held.hip[2] - 0.14]
	give.turn = [held.turn[0] - 10, held.turn[1] + twist, held.turn[2]]
	give.chest = [held.chest[0] + 12, held.chest[1], held.chest[2]]
	give.head = [held.head[0] + 12, held.head[1], held.head[2]]
	give.tail = [-22, 0]
	return {"len": 0.5, "keys": [[0.06, "x", give], [0.28, "b", held], [0.5, "s", held]]}

# ---------------------------------------------------------------- Blitzo: all of him, every time

static func _blitzo() -> Dictionary:
	var m := _taken(1.0, "flail", "wide")
	m.ko = _ko(-1.0, 0.85, 0.06, [150, 10, 20, 0, 0, 40, 0, 0, 1], [30, 40, 20, 0, 0, 40, 0, 0, 1])
	# A haymaker from somewhere behind him; he nearly goes over with it.
	m.attack = _move(0.46, [0.18, 0.37], 0.22, 0.86, [
		[0.18, "o", {"hip": [-0.06, -0.24, -0.12], "turn": [4, -64, 8], "chest": [2, -40, 6], "head": [-6, 88, -8], "al": "wide", "ar": "wild", "fl": [0.12, 0.1, 0.12, -20, 14], "tail": [-16, -20]}],
		[0.31, "s", {"hip": [0, 0.0, 0.1], "turn": [14, -52, 6], "chest": [6, -38, 0], "head": [-14, 78, -8], "al": "flail", "ar": "wild", "fl": [0.1, 0.24, 0.42, -26, 10], "fr": [-0.1, 0.16, -0.36, 56, -20], "tail": [-24, 0]}],
		[0.39, "s", {"hip": [0.02, -0.16, 0.16], "turn": [14, -14, 0], "chest": [10, -20, 0], "head": [-10, 34, 0], "al": "wide", "ar": [50, 74, 30, 10, 0, 62, 0, 8, 0], "fl": [0.13, 0, 0.32, 0, 18], "fr": [-0.12, 0.02, -0.24, 30, -20]}],
		[0.46, "x", {"hip": [0.07, -0.2, 0.24], "turn": [16, 44, -6], "chest": [14, 36, -4], "head": [-10, -72, 0], "al": "back", "ar": "hook", "fl": [0.13, 0, 0.32, 0, 22], "fr": [-0.1, 0.08, -0.18, 54, 10], "tail": [-10, 24]}],
		[0.6, "o", {"hip": [0.14, -0.24, 0.26], "turn": [24, 84, -10], "chest": [18, 42, -8], "head": [-4, -86, 8], "al": "back", "ar": [80, -8, 40, 60, 6, 62, 14, 8, 0], "fl": [0.13, 0, 0.32, 0, 34], "fr": [0.02, 0.16, 0.02, 40, 40], "tail": [4, 34]}],
		[0.74, "s", {"hip": [0.1, -0.2, 0.18], "turn": [12, 40, 6], "chest": [6, 16, 8], "head": [-8, -36, -8], "al": "wide", "ar": "flail", "fl": [0.13, 0, 0.32, 0, 24], "fr": [-0.08, 0, 0.0, 0, -10], "tail": [0, -20]}],
	], {"trail": [["hand_r", 0.33, 0.56]]})
	# Both fists over his head and down, with his feet off the floor when they land.
	m.skill = _move(0.6, [0.2, 0.5], 0.62, 0.98, [
		[0.2, "o", {"hip": [0, -0.34, -0.1], "turn": [26, 0, 0], "chest": [18, 0, 0], "head": [-24, 0, 0], "al": "back", "ar": "back", "tail": [-20, 0]}],
		[0.36, "o", {"hip": [0, 0.04, 0.0], "turn": [-22, 0, 0], "chest": [-30, 0, 0], "head": [10, 0, 0], "al": "over", "ar": "over", "fl": [0.07, 0.3, -0.28, 60, 8], "fr": [-0.07, 0.38, -0.34, 70, -8], "tail": [-40, 0]}],
		[0.5, "s", {"hip": [0, 0.02, 0.06], "turn": [6, 0, 0], "chest": [-12, 0, 0], "head": [-4, 0, 0], "al": "over", "ar": "over", "fl": [0.12, 0.06, 0.2, -10, 12], "fr": [-0.12, 0.1, 0.1, 0, -12], "tail": [-20, 0]}],
		[0.6, "x", {"hip": [0, -0.34, 0.16], "turn": [42, 0, 0], "chest": [32, 0, 0], "head": [-36, 0, 0], "al": "slam", "ar": "slam", "fl": [0.15, 0, 0.26, 0, 18], "fr": [-0.15, 0, 0.1, 0, -18], "tail": [44, 0]}],
		[0.82, "s", {"hip": [0, -0.36, 0.15], "turn": [44, 0, 0], "chest": [32, 0, 0], "head": [-34, 0, 0], "al": "floor", "ar": "floor", "fl": [0.15, 0, 0.26, 0, 18], "fr": [-0.15, 0, 0.1, 0, -18], "tail": [20, 0]}],
	], {"trail": [["hand_l", 0.48, 0.64], ["hand_r", 0.48, 0.64]]})
	# A front flip, all the way over, and the heel comes down first.
	m.smash = _move(0.74, [0.24, 0.72], 0.8, 1.16, [
		[0.24, "o", {"hip": [0, -0.42, -0.12], "turn": [34, 0, 0], "chest": [22, 0, 0], "head": [-30, 0, 0], "al": "back", "ar": "back", "tail": [-24, 0]}],
		[0.36, "o", {"hip": [0, 0.05, 0], "turn": [0, 0, 0], "chest": [-10, 0, 0], "head": [0, 0, 0], "al": "high", "ar": "high", "fl": [0.05, 0.1, -0.2, 60, 6], "fr": [-0.05, 0.16, -0.1, 60, -6], "tail": [-30, 0], "spin": [40, 0, 0]}],
		[0.56, "l", {"hip": [0, -0.02, 0], "turn": [50, 0, 0], "chest": [34, 0, 0], "head": [30, 0, 0], "al": [70, 14, 60, 20, 0, 60, 0, 0, 0], "ar": [70, 14, 60, 20, 0, 60, 0, 0, 0], "fl": [0.06, 0.42, 0.26, 20, 6], "fr": [-0.06, 0.42, 0.24, 20, -6], "tail": [-10, 0], "spin": [230, 0, 0]}],
		[0.67, "l", {"hip": [0, 0, 0.04], "turn": [0, 0, 0], "chest": [6, 0, 0], "head": [0, 0, 0], "al": "wide", "ar": "wide", "fl": [0.05, 0.1, 0.1, 10, 6], "fr": [-0.04, 0.72, 0.66, -60, -4], "tail": [-30, 0], "spin": [340, 0, 0]}],
		[0.74, "x", {"hip": [0, -0.2, 0.14], "turn": [8, 10, 0], "chest": [20, 0, 0], "head": [-14, 0, 0], "al": "back", "ar": "wide", "fl": [0.1, 0, 0.02, 0, 14], "fr": [-0.04, 0.22, 0.72, -10, -4], "tail": [40, 0], "spin": [360, 0, 0]}],
		[0.84, "o", {"hip": [0, -0.36, 0.12], "turn": [30, 6, 0], "chest": [28, 0, 0], "head": [-30, 0, 0], "al": "floor", "ar": "back", "fl": [0.12, 0, 0.0, 0, 16], "fr": [-0.08, 0, 0.44, 0, -6], "tail": [24, 0], "spin": [360, 0, 0]}],
		[1.02, "s", {"hip": [0, -0.32, 0.12], "turn": [26, 4, 0], "chest": [22, 0, 0], "head": [-26, 0, 0], "al": "floor", "ar": "back", "fl": [0.12, 0, 0.0, 0, 16], "fr": [-0.08, 0, 0.44, 0, -6], "tail": [6, 0], "spin": [360, 0, 0]}],
	], {"spin": [360, 0, 0], "trail": [["foot_r", 0.58, 0.8]]})
	# Round and round and round, then both fists into the floor.
	m.all = _move(0.98, [0.26, 0.9], 0.5, 1.36, [
		[0.24, "o", {"hip": [0, -0.28, 0], "turn": [12, -72, 0], "chest": [8, -44, 0], "head": [-10, 60, 0], "al": "across", "ar": "wild", "tail": [-12, -24]}],
		[0.42, "i", {"hip": [0, 0.0, 0], "turn": [6, 10, 0], "chest": [0, 10, 0], "head": [0, 0, 0], "al": "wide", "ar": "wide", "fl": [0.08, 0.12, 0.1, 30, 10], "fr": [-0.1, 0.34, -0.2, 40, -10], "tail": [-30, 0], "spin": [0, 240, 0]}],
		[0.76, "l", {"hip": [0, 0.02, 0], "turn": [4, 10, 0], "chest": [0, 10, 0], "head": [0, 0, 0], "al": "wide", "ar": "wide", "fl": [0.06, 0.12, 0.05, 40, 10], "fr": [-0.12, 0.4, -0.24, 40, -10], "tail": [-34, 0], "spin": [0, 960, 0]}],
		[0.88, "o", {"hip": [0, 0.04, 0], "turn": [-14, 0, 0], "chest": [-26, 0, 0], "head": [6, 0, 0], "al": "over", "ar": "over", "fl": [0.1, 0.16, -0.1, 40, 10], "fr": [-0.1, 0.2, -0.14, 40, -10], "tail": [-30, 0], "spin": [0, 1080, 0]}],
		[0.98, "x", {"hip": [0, -0.44, 0.16], "turn": [48, 0, 0], "chest": [34, 0, 0], "head": [-40, 0, 0], "al": "floor", "ar": "floor", "fl": [0.17, 0, 0.18, 0, 20], "fr": [-0.17, 0, 0.0, 0, -20], "tail": [44, 0], "spin": [0, 1080, 0]}],
		[1.22, "s", {"hip": [0, -0.42, 0.15], "turn": [46, 0, 0], "chest": [32, 0, 0], "head": [-40, 0, 0], "al": "floor", "ar": "floor", "fl": [0.17, 0, 0.18, 0, 20], "fr": [-0.17, 0, 0.0, 0, -20], "tail": [16, 0], "spin": [0, 1080, 0]}],
	], {"reach": 0.9, "spin": [0, 1080, 0], "trail": [["hand_l", 0.3, 0.86], ["hand_r", 0.3, 0.86]]})
	# He jumps for whoever it is, fist first.
	m.help = {"hit": 0.48, "len": 1.2, "keys": [
		[0.2, "o", {"hip": [0, -0.32, 0], "turn": [20, 0, 0], "chest": [16, 0, 0], "head": [-10, 0, 0], "al": "low", "ar": "dip", "tail": [-14, 0]}],
		[0.42, "o", {"hip": [0, 0.34, 0.04], "turn": [-8, 14, 0], "chest": [-12, 10, 0], "head": [-10, 0, -8], "al": "hip", "ar": "high", "fl": [0.08, 0.36, 0.06, 40, 8], "fr": [-0.08, 0.56, 0.12, 50, -8], "tail": [-10, 0]}],
		[0.66, "i", {"hip": [0, -0.26, 0.02], "turn": [14, 6, 0], "chest": [12, 0, 0], "head": [-10, 0, 0], "al": "low", "ar": "fist", "tail": [14, 0]}],
		[0.86, "b", {"hip": [0, -0.06, 0.02], "turn": [2, 6, 0], "chest": [2, 0, 0], "head": [-8, 0, -8], "al": "hip", "ar": "fist"}],
		[1.2, "s", {}]]}
	m.guard = {"len": 0.34, "keys": [
		[0.16, "o", {"hip": [0, -0.3, -0.06], "turn": [26, 0, 0], "chest": [26, 0, 0], "head": [18, 0, 0], "al": [104, -4, 74, 40, 0, 40, 0, 12, 0], "ar": [96, -4, 82, 40, 0, 40, 0, 12, 0], "fl": [0.14, 0, 0.12, 0, 18], "fr": [-0.14, 0, -0.1, 0, -18], "tail": [20, 0]}],
		[0.34, "s", {"hip": [0, -0.27, -0.05], "turn": [24, 0, 0], "chest": [24, 0, 0], "head": [14, 0, 0], "al": [102, -4, 74, 40, 0, 40, 0, 12, 0], "ar": [94, -4, 82, 40, 0, 40, 0, 12, 0], "fl": [0.14, 0, 0.12, 0, 18], "fr": [-0.14, 0, -0.1, 0, -18], "tail": [16, 0]}]]}
	m.block = _block(m.guard, 14.0)
	m.revive = _revive([[0.66, "o", {"hip": [0, 0.26, 0.02], "turn": [-6, 0, 0], "chest": [-12, 0, 0], "head": [-12, 0, 0], "al": "v", "ar": "v", "fl": [0.12, 0.36, 0.06, 40, 10], "fr": [-0.12, 0.36, 0.0, 40, -10], "tail": [-20, 0]}],
		[0.88, "i", {"hip": [0, -0.28, 0.0], "turn": [16, 0, 0], "chest": [14, 0, 0], "head": [-10, 0, 0], "al": "fist", "ar": "fist", "tail": [16, 0]}]])
	# He jumps up and down with both arms in the air until somebody stops him.
	m.win = {"len": 2.1, "loop": 0.5, "keys": [
		[0.2, "o", {"hip": [0, -0.3, 0], "turn": [16, 0, 0], "chest": [14, 0, 0], "head": [-14, 0, 0], "al": "low", "ar": "low", "fl": [0.08, 0, 0.0, 0, 14], "fr": [-0.08, 0, 0.0, 0, -14], "tail": [-10, 0]}],
		[0.5, "s", {"hip": [0, -0.16, 0], "turn": [8, 0, 0], "chest": [4, 0, 0], "head": [-10, 0, 0], "al": "fist", "ar": "fist", "fl": [0.08, 0, 0.0, 0, 14], "fr": [-0.08, 0, 0.0, 0, -14], "tail": [6, 0]}],
		[0.76, "o", {"hip": [0, 0.24, 0], "turn": [-4, 8, 0], "chest": [-10, 0, 0], "head": [-10, 0, -8], "al": "v", "ar": "v", "fl": [0.14, 0.3, 0.1, 40, 12], "fr": [-0.14, 0.5, 0.0, 50, -12], "tail": [-16, 0]}],
		[1.02, "i", {"hip": [0, -0.2, 0], "turn": [10, 4, 0], "chest": [6, 0, 0], "head": [-10, 0, 0], "al": "fist", "ar": "fist", "fl": [0.1, 0, 0.0, 0, 14], "fr": [-0.1, 0, 0.0, 0, -14], "tail": [10, 0]}],
		[1.3, "o", {"hip": [0, 0.26, 0], "turn": [-4, -8, 0], "chest": [-10, 0, 0], "head": [-10, 0, 8], "al": "v", "ar": "v", "fl": [0.14, 0.52, 0.0, 50, 12], "fr": [-0.14, 0.32, 0.1, 40, -12], "tail": [-16, 0]}],
		[1.56, "i", {"hip": [0, -0.22, 0], "turn": [10, 0, 0], "chest": [8, 0, 0], "head": [-10, 0, 0], "al": "fist", "ar": "fist", "fl": [0.1, 0, 0.0, 0, 14], "fr": [-0.1, 0, 0.0, 0, -14], "tail": [10, 0]}],
		[1.82, "s", {"hip": [0.05, -0.08, 0], "turn": [2, 10, 4], "chest": [0, 0, -6], "head": [-10, 0, -10], "al": "fist", "ar": "v", "fl": [0.1, 0, 0.0, 0, 14], "fr": [-0.1, 0.03, 0.0, 20, -14], "tail": [0, 0]}],
		[2.1, "s", {"hip": [0, -0.16, 0], "turn": [8, 0, 0], "chest": [4, 0, 0], "head": [-10, 0, 0], "al": "fist", "ar": "fist", "fl": [0.08, 0, 0.0, 0, 14], "fr": [-0.08, 0, 0.0, 0, -14], "tail": [6, 0]}]]}
	return m

# ---------------------------------------------------------------- Torque: from behind a shut guard

static func _torque() -> Dictionary:
	var m := _taken(-1.0, "shell", "guard")
	m.down = _kneel("al", 26.0)
	m.stagger = _taken(-0.4, "shell", "guard").stagger
	m.ko = _ko(1.0, 1.0, 0.2, [40, 0, 70, 30, 0, 40, 0, 0, 0], [60, 0, 70, 30, 0, 40, 0, 0, 0])
	# One, two: the jab finds it, the cross is what hurts.
	m.attack = _move(0.52, [0.12, 0.3], 0.1, 0.78, [
		[0.12, "o", {"hip": [0, -0.19, -0.07], "turn": [8, -32, 0], "chest": [12, -6, 0], "head": [2, 34, 0]}],
		[0.24, "s", {"hip": [0, -0.06, 0.08], "turn": [12, -30, 0], "chest": [10, -8, 0], "head": [0, 34, 0], "fl": [0.05, 0.12, 0.36, -16, 4], "fr": [-0.07, 0.07, -0.26, 36, -30]}],
		[0.34, "x", {"hip": [0, -0.15, 0.16], "turn": [10, -46, 0], "chest": [10, -26, 0], "head": [0, 64, 0], "al": "punch", "ar": "guard", "fl": [0.05, 0, 0.32, 0, 4], "fr": [-0.07, 0.02, -0.24, 26, -34], "tail": [0, -10]}],
		[0.44, "s", {"hip": [0, -0.18, 0.12], "turn": [12, -40, 0], "chest": [12, -20, 0], "head": [0, 54, 0], "al": "guard", "ar": "cock", "fl": [0.05, 0, 0.32, 0, 4], "fr": [-0.07, 0.02, -0.24, 26, -34]}],
		[0.52, "x", {"hip": [0.03, -0.2, 0.25], "turn": [14, 32, 0], "chest": [12, 30, 0], "head": [0, -56, 0], "al": "guard", "ar": "punch", "fl": [0.05, 0, 0.32, 0, 4], "fr": [-0.06, 0.06, -0.24, 54, -4], "tail": [-6, 14]}],
		[0.67, "s", {"hip": [0.03, -0.21, 0.26], "turn": [14, 35, 0], "chest": [12, 32, 0], "head": [0, -60, 0], "al": "guard", "ar": "punch", "fl": [0.05, 0, 0.32, 0, 4], "fr": [-0.06, 0.06, -0.24, 54, -4], "tail": [4, 16]}],
	], {"trail": [["hand_l", 0.26, 0.36], ["hand_r", 0.45, 0.57]]})
	# Low, square, and both palms: a door being shut.
	m.skill = _move(0.54, [0.2, 0.38], 0.1, 0.86, [
		[0.2, "o", {"hip": [0, -0.32, -0.12], "turn": [14, 0, 0], "chest": [14, 0, 0], "head": [-16, 0, 0], "al": [-46, 20, 128, 6, 40, 90, 0, 4, 1], "ar": [-46, 20, 128, 6, 40, 90, 0, 4, 1], "fl": [0.09, 0, 0.1, 0, 10], "fr": [-0.09, 0, -0.12, 0, -14]}],
		[0.32, "s", {"hip": [0, -0.1, 0.08], "turn": [18, 0, 0], "chest": [12, 0, 0], "head": [-18, 0, 0], "al": [-46, 20, 128, 6, 40, 90, 0, 4, 1], "ar": [-46, 20, 128, 6, 40, 90, 0, 4, 1], "fl": [0.08, 0.13, 0.4, -20, 8], "fr": [-0.08, 0.07, -0.28, 40, -10]}],
		[0.44, "s", {"hip": [0, -0.32, 0.1], "turn": [16, 0, 0], "chest": [12, 0, 0], "head": [-18, 0, 0], "al": [-30, 16, 120, 6, 50, 94, 0, 4, 1], "ar": [-30, 16, 120, 6, 50, 94, 0, 4, 1], "fl": [0.1, 0, 0.34, 0, 10], "fr": [-0.09, 0, -0.28, 26, -16]}],
		[0.54, "x", {"hip": [0, -0.25, 0.32], "turn": [24, 0, 0], "chest": [16, 0, 0], "head": [-26, 0, 0], "al": "palm", "ar": "palm", "fl": [0.1, 0, 0.34, 0, 10], "fr": [-0.09, 0.07, -0.3, 54, -8], "tail": [24, 0]}],
		[0.76, "s", {"hip": [0, -0.26, 0.35], "turn": [26, 0, 0], "chest": [16, 0, 0], "head": [-28, 0, 0], "al": "palm", "ar": "palm", "fl": [0.1, 0, 0.34, 0, 10], "fr": [-0.09, 0.07, -0.3, 54, -8], "tail": [6, 0]}],
	], {"trail": [["hand_l", 0.44, 0.58], ["hand_r", 0.44, 0.58]]})
	# He turns his back on it, and the heel goes through.
	m.smash = _move(0.62, [0.16, 0.36], 0.14, 1.08, [
		[0.16, "o", {"hip": [0, -0.22, -0.06], "turn": [8, -34, 0], "chest": [10, -10, 0], "head": [0, 40, 0]}],
		[0.28, "s", {"hip": [0, -0.06, 0.02], "turn": [10, 0, 0], "chest": [10, 0, 0], "head": [0, 10, 0], "fl": [-0.12, 0.12, 0.02, -10, 4], "fr": [-0.05, 0.1, -0.16, 30, -20], "spin": [0, 20, 0]}],
		[0.46, "s", {"hip": [-0.06, -0.26, 0.0], "turn": [20, 24, 0], "chest": [24, 10, 0], "head": [0, 40, 0], "al": "shell", "ar": "shell", "fl": [-0.18, 0, -0.05, 0, 10], "fr": [-0.05, 0.36, 0.06, 40, 0], "tail": [0, -20], "spin": [0, 150, 0]}],
		[0.62, "x", {"hip": [-0.06, -0.03, -0.14], "turn": [62, 6, 0], "chest": [12, 4, 0], "head": [-34, 40, 0], "al": "shell", "ar": "back", "fl": [-0.18, 0, -0.05, 0, 10], "fr": [0.02, 0.92, -0.72, -86, 0], "tail": [30, 40], "spin": [0, 186, 0]}],
		[0.78, "s", {"hip": [-0.06, -0.04, -0.15], "turn": [64, 6, 0], "chest": [12, 4, 0], "head": [-36, 42, 0], "al": "shell", "ar": "back", "fl": [-0.18, 0, -0.05, 0, 10], "fr": [0.02, 0.94, -0.74, -86, 0], "tail": [20, 44], "spin": [0, 188, 0]}],
		[0.96, "s", {"hip": [0, -0.22, 0], "turn": [16, 0, 0], "chest": [12, 0, 0], "head": [0, 0, 0], "fl": [-0.1, 0.05, 0.0, 20, 4], "fr": [-0.06, 0.1, -0.04, 20, -20], "spin": [0, 360, 0]}],
	], {"spin": [0, 360, 0], "near": 0.2, "trail": [["foot_r", 0.46, 0.68]]})
	# One knee up, one stamp, and everybody feels it.
	m.all = _move(0.68, [0.28, 0.48], 0.12, 1.06, [
		[0.2, "o", {"hip": [0, -0.18, -0.06], "turn": [10, 0, 0], "chest": [12, 0, 0], "head": [0, 0, 0], "al": "shell", "ar": "shell"}],
		[0.46, "o", {"hip": [0.05, 0.0, 0.0], "turn": [-14, 0, -6], "chest": [-12, 0, 0], "head": [8, 0, 0], "al": "wide", "ar": "wide", "fl": [0.02, 0.02, 0.05, 20, 4], "fr": [-0.06, 0.66, 0.34, -10, -4], "tail": [-24, 0]}],
		[0.58, "s", {"hip": [0.05, 0.03, 0.0], "turn": [-16, 0, -6], "chest": [-14, 0, 0], "head": [10, 0, 0], "al": "v", "ar": "v", "fl": [0.02, 0, 0.0, 24, 4], "fr": [-0.06, 0.74, 0.36, -14, -4], "tail": [-20, 0]}],
		[0.68, "x", {"hip": [0, -0.36, 0.12], "turn": [22, 0, 0], "chest": [18, 0, 0], "head": [-22, 0, 0], "al": [30, 44, 40, 10, 0, 60, 0, -4, 0], "ar": [30, 44, 40, 10, 0, 60, 0, -4, 0], "fl": [0.12, 0, -0.06, 0, 16], "fr": [-0.12, 0, 0.32, 0, -8], "tail": [40, 0]}],
		[0.94, "s", {"hip": [0, -0.34, 0.12], "turn": [22, 0, 0], "chest": [16, 0, 0], "head": [-22, 0, 0], "al": [30, 44, 40, 10, 0, 60, 0, -4, 0], "ar": [30, 44, 40, 10, 0, 60, 0, -4, 0], "fl": [0.12, 0, -0.06, 0, 16], "fr": [-0.12, 0, 0.32, 0, -8], "tail": [14, 0]}],
	], {"reach": 0.5, "trail": [["foot_r", 0.58, 0.72]]})
	# He claps it together and holds it there: checked.
	m.help = {"hit": 0.46, "len": 1.15, "keys": [
		[0.26, "o", {"hip": [0, -0.08, -0.03], "turn": [-6, 0, 0], "chest": [-10, 0, 0], "head": [-4, 0, 0], "al": [60, 70, 40, 10, 0, 80, 0, 4, 1], "ar": [60, 70, 40, 10, 0, 80, 0, 4, 1], "tail": [-10, 0]}],
		[0.46, "x", {"hip": [0, -0.2, 0.05], "turn": [14, 0, 0], "chest": [14, 0, 0], "head": [-10, 0, 0], "al": [62, 2, 40, 14, 10, 70, 0, 4, 1], "ar": [62, 2, 40, 14, 10, 70, 0, 4, 1], "tail": [16, 0]}],
		[0.8, "s", {"hip": [0, -0.16, 0.05], "turn": [10, 0, 0], "chest": [8, 0, 0], "head": [-6, 0, 0], "al": [62, 2, 40, 14, 10, 70, 0, 4, 1], "ar": [62, 2, 40, 14, 10, 70, 0, 4, 1]}],
		[1.15, "s", {}]]}
	m.guard = {"len": 0.34, "keys": [
		[0.16, "o", {"hip": [0, -0.29, -0.06], "turn": [18, 0, 0], "chest": [22, 0, 0], "head": [14, 0, 0], "al": [70, -2, 88, 22, -10, 20, 0, 12, 0], "ar": [70, -2, 88, 22, -10, 20, 0, 12, 0], "fl": [0.1, 0, 0.16, 0, 8], "fr": [-0.1, 0, -0.2, 0, -24]}],
		[0.34, "s", {"hip": [0, -0.25, -0.05], "turn": [16, 0, 0], "chest": [20, 0, 0], "head": [10, 0, 0], "al": [68, -2, 88, 22, -10, 20, 0, 12, 0], "ar": [68, -2, 88, 22, -10, 20, 0, 12, 0], "fl": [0.1, 0, 0.16, 0, 8], "fr": [-0.1, 0, -0.2, 0, -24]}]]}
	m.block = _block(m.guard, 0.0)
	m.revive = _revive([[0.7, "b", {"hip": [0, -0.03, 0.0], "turn": [-2, 0, 0], "chest": [-10, 0, 0], "head": [-4, 0, 0], "al": [24, 34, 100, 40, 0, 40, 0, 4, 0], "ar": [24, 34, 100, 40, 0, 40, 0, 4, 0]}],
		[1.0, "s", {"hip": [0, -0.05, 0.0], "turn": [0, 0, 0], "chest": [-6, 0, 0], "head": [2, 0, 0], "al": "guard", "ar": "guard"}]])
	# Both arms up, bent, like the poster; then he checks one of them.
	m.win = {"len": 3.0, "loop": 0.9, "keys": [
		[0.25, "o", {"hip": [0, -0.16, 0], "turn": [10, 0, 0], "chest": [14, 0, 0], "head": [10, 0, 0], "al": "cross", "ar": "cross", "fl": [0.1, 0, 0, 0, 14], "fr": [-0.1, 0, 0, 0, -14], "tail": [0, 0]}],
		[0.9, "b", {"hip": [0, -0.05, 0], "turn": [-4, 0, 0], "chest": [-10, 0, 0], "head": [-4, 0, 0], "al": [92, 74, 96, -6, 10, 0, 0, 8, 0], "ar": [92, 74, 96, -6, 10, 0, 0, 8, 0], "fl": [0.1, 0, 0, 0, 14], "fr": [-0.1, 0, 0, 0, -14], "tail": [0, 0]}],
		[1.5, "s", {"hip": [0.02, -0.06, 0], "turn": [-4, 4, 0], "chest": [-8, 4, 0], "head": [-2, 38, 0], "al": [92, 74, 104, -6, 10, 0, 0, 10, 0], "ar": [92, 74, 96, -6, 10, 0, 0, 8, 0], "fl": [0.1, 0, 0, 0, 14], "fr": [-0.1, 0, 0, 0, -14], "tail": [0, 6]}],
		[2.2, "s", {"hip": [-0.02, -0.06, 0], "turn": [-4, -4, 0], "chest": [-8, -4, 0], "head": [-2, -38, 0], "al": [92, 74, 96, -6, 10, 0, 0, 8, 0], "ar": [92, 74, 104, -6, 10, 0, 0, 10, 0], "fl": [0.1, 0, 0, 0, 14], "fr": [-0.1, 0, 0, 0, -14], "tail": [0, -6]}],
		[3.0, "s", {"hip": [0, -0.05, 0], "turn": [-4, 0, 0], "chest": [-10, 0, 0], "head": [-4, 0, 0], "al": [92, 74, 96, -6, 10, 0, 0, 8, 0], "ar": [92, 74, 96, -6, 10, 0, 0, 8, 0], "fl": [0.1, 0, 0, 0, 14], "fr": [-0.1, 0, 0, 0, -14], "tail": [0, 0]}]]}
	return m

# ---------------------------------------------------------------- Claude: wrong hand first, fast and low

static func _claude() -> Dictionary:
	var m := _taken(1.0, "guard", "flail")
	m.down = _taken(0.5, "guard", "flail").down
	m.stagger = _taken(0.6, "guard", "flail").stagger
	m.ko = _ko(-1.0, 1.0, 0.24, [96, 0, 30, 20, 20, 40, 0, 0, 1], [50, 0, 80, 30, 20, 40, 0, 0, 0])
	# In under it, and one straight left up from the back foot.
	m.attack = _move(0.42, [0.13, 0.32], 0.1, 0.68, [
		[0.13, "o", {"hip": [0.03, -0.27, -0.1], "turn": [16, 42, 0], "chest": [14, 24, 0], "head": [-16, -56, 0], "al": "cock", "ar": "low", "tail": [-10, 14]}],
		[0.26, "s", {"hip": [0, -0.12, 0.1], "turn": [26, 34, 0], "chest": [14, 20, 0], "head": [-24, -46, 0], "al": "cock", "ar": "guard", "fl": [0.06, 0.08, -0.34, 46, 24], "fr": [-0.05, 0.14, 0.4, -20, -6], "tail": [-20, 0]}],
		[0.35, "s", {"hip": [-0.01, -0.24, 0.14], "turn": [18, 12, 0], "chest": [12, 8, 0], "head": [-18, -16, 0], "al": [40, 6, 60, 8, 0, 66, 0, 8, 0], "ar": "guard", "fl": [0.06, 0.03, -0.3, 34, 20], "fr": [-0.06, 0, 0.36, 0, -6]}],
		[0.42, "x", {"hip": [-0.03, -0.22, 0.27], "turn": [18, -34, 0], "chest": [10, -28, 0], "head": [-16, 54, 0], "al": "punch", "ar": "low", "fl": [0.05, 0.06, -0.28, 52, 4], "fr": [-0.06, 0, 0.36, 0, -6], "tail": [-6, -14]}],
		[0.56, "s", {"hip": [-0.03, -0.24, 0.29], "turn": [20, -38, 0], "chest": [12, -32, 0], "head": [-16, 60, 0], "al": "punch", "ar": "low", "fl": [0.05, 0.06, -0.28, 52, 4], "fr": [-0.06, 0, 0.36, 0, -6], "tail": [6, -18]}],
	], {"trail": [["hand_l", 0.33, 0.47]]})
	# Three quick ones, the way he types.
	m.skill = _move(0.62, [0.12, 0.3], 0.08, 0.86, [
		[0.12, "o", {"hip": [0, -0.24, -0.08], "turn": [16, 20, 0], "chest": [14, 6, 0], "head": [-16, -22, 0], "al": "guard", "ar": "guard"}],
		[0.24, "s", {"hip": [0, -0.12, 0.08], "turn": [22, 20, 0], "chest": [14, 6, 0], "head": [-22, -22, 0], "al": "guard", "ar": "cock", "fl": [0.06, 0.07, -0.32, 44, 24], "fr": [-0.05, 0.13, 0.38, -18, -6]}],
		[0.34, "x", {"hip": [0, -0.22, 0.18], "turn": [16, 38, 0], "chest": [10, 22, 0], "head": [-14, -52, 0], "al": "guard", "ar": "punch", "fl": [0.06, 0.02, -0.28, 26, 20], "fr": [-0.06, 0, 0.36, 0, -6], "tail": [0, 10]}],
		[0.41, "s", {"hip": [0, -0.24, 0.14], "turn": [16, 14, 0], "chest": [10, 6, 0], "head": [-14, -18, 0], "al": "cock", "ar": "guard", "fl": [0.06, 0.02, -0.28, 26, 20], "fr": [-0.06, 0, 0.36, 0, -6]}],
		[0.48, "x", {"hip": [0, -0.23, 0.22], "turn": [18, -26, 0], "chest": [10, -22, 0], "head": [-14, 42, 0], "al": "punch", "ar": "guard", "fl": [0.05, 0.05, -0.28, 46, 8], "fr": [-0.06, 0, 0.36, 0, -6], "tail": [0, -10]}],
		[0.55, "s", {"hip": [0, -0.26, 0.16], "turn": [18, 10, 0], "chest": [12, 4, 0], "head": [-14, -12, 0], "al": "guard", "ar": [-50, 34, 116, 10, 0, 60, 0, 8, 0], "fl": [0.06, 0.02, -0.28, 26, 20], "fr": [-0.06, 0, 0.36, 0, -6]}],
		[0.62, "x", {"hip": [0.02, -0.2, 0.28], "turn": [16, 46, 0], "chest": [10, 30, 0], "head": [-14, -68, 0], "al": "guard", "ar": "hook", "fl": [0.06, 0.04, -0.28, 40, 30], "fr": [-0.06, 0, 0.36, 0, 4], "tail": [-6, 18]}],
		[0.76, "s", {"hip": [0.03, -0.22, 0.28], "turn": [18, 52, 0], "chest": [10, 32, 0], "head": [-14, -74, 0], "al": "guard", "ar": "hook", "fl": [0.06, 0.04, -0.28, 40, 30], "fr": [-0.06, 0, 0.36, 0, 4], "tail": [6, 22]}],
	], {"trail": [["hand_r", 0.26, 0.36], ["hand_l", 0.42, 0.5], ["hand_r", 0.55, 0.68]]})
	# Up, both paws round a hammer nobody can see, and down goes the lot.
	m.smash = _move(0.72, [0.26, 0.66], 0.55, 1.12, [
		[0.26, "o", {"hip": [0, -0.42, -0.1], "turn": [32, 26, 0], "chest": [22, 20, 0], "head": [-34, -40, 0], "al": "dip", "ar": [-10, -10, 70, 40, 0, 30, 0, 0, 0], "tail": [-20, 14]}],
		[0.42, "o", {"hip": [0, 0.04, 0.0], "turn": [-10, 20, 0], "chest": [-26, 14, 0], "head": [0, -26, 0], "al": [168, 2, 40, 16, 0, 60, 0, 12, 0], "ar": [160, -4, 50, 20, 0, 60, 0, 12, 0], "fl": [0.05, 0.42, -0.3, 80, 10], "fr": [-0.05, 0.2, 0.0, 50, -4], "tail": [-36, 0]}],
		[0.58, "s", {"hip": [0, 0.05, 0.02], "turn": [-16, 10, 0], "chest": [-32, 6, 0], "head": [6, -10, 0], "al": [174, 2, 60, 16, 0, 60, 0, 12, 0], "ar": [168, -4, 66, 20, 0, 60, 0, 12, 0], "fl": [0.05, 0.48, -0.26, 80, 10], "fr": [-0.05, 0.34, 0.1, 40, -4], "tail": [-30, 0]}],
		[0.72, "x", {"hip": [0, -0.42, 0.16], "turn": [46, 0, 0], "chest": [32, 0, 0], "head": [-40, 0, 0], "al": [50, 0, 6, 16, -6, 60, 0, 2, 0], "ar": [50, 0, 6, 16, -6, 60, 0, 2, 0], "fl": [0.12, 0.04, -0.3, 50, 14], "fr": [-0.1, 0, 0.3, 0, -8], "tail": [46, 0]}],
		[0.96, "s", {"hip": [0, -0.44, 0.16], "turn": [48, 0, 0], "chest": [32, 0, 0], "head": [-40, 0, 0], "al": [36, 0, 6, 16, -6, 60, 0, 0, 0], "ar": [36, 0, 6, 16, -6, 60, 0, 0, 0], "fl": [0.12, 0.04, -0.3, 50, 14], "fr": [-0.1, 0, 0.3, 0, -8], "tail": [16, 0]}],
	], {"trail": [["hand_l", 0.58, 0.76], ["hand_r", 0.58, 0.76]]})
	# Down on one paw and all the way round, a leg out: everything standing gets it.
	m.all = _move(0.7, [0.2, 0.4], 0.16, 1.1, [
		[0.2, "o", {"hip": [0, -0.26, -0.06], "turn": [16, 36, 0], "chest": [14, 30, 0], "head": [-16, -60, 0], "al": "wild", "ar": "across", "tail": [-10, 20]}],
		[0.34, "s", {"hip": [0, -0.1, 0.04], "turn": [20, 20, 0], "chest": [14, 20, 0], "head": [-20, -40, 0], "al": "wild", "ar": "flail", "fl": [0.06, 0.16, -0.2, 40, 10], "fr": [0.06, 0.14, 0.06, 0, -6], "spin": [0, 20, 0]}],
		[0.48, "s", {"hip": [0.02, -0.5, 0.0], "turn": [28, 0, -10], "chest": [28, 0, -10], "head": [-20, 0, 0], "al": "wide", "ar": "floor", "fl": [0.62, 0.03, 0.0, 0, 80], "fr": [0.16, 0, -0.05, 34, -10], "tail": [-46, 0], "spin": [0, -60, 0]}],
		[0.8, "l", {"hip": [0.02, -0.5, 0.0], "turn": [28, 0, -10], "chest": [28, 0, -10], "head": [-20, 0, 0], "al": "wide", "ar": "floor", "fl": [0.62, 0.03, 0.0, 0, 80], "fr": [0.16, 0, -0.05, 34, -10], "tail": [-46, 0], "spin": [0, -330, 0]}],
		[0.98, "s", {"hip": [0, -0.3, 0.04], "turn": [20, 20, 0], "chest": [16, 8, 0], "head": [-20, -24, 0], "al": "low", "ar": "low", "fl": [0.1, 0.03, -0.14, 20, 30], "tail": [-10, 0], "spin": [0, -360, 0]}],
	], {"reach": 0.7, "spin": [0, -360, 0], "trail": [["foot_l", 0.44, 0.84]]})
	# He types it, hard, on nothing at all, and hits return.
	m.help = {"hit": 0.62, "len": 1.25, "keys": [
		[0.14, "o", {"hip": [0, -0.16, 0.02], "turn": [14, 6, 0], "chest": [16, 0, 0], "head": [14, -6, 0], "al": "keys", "ar": [38, 10, 66, 26, -8, 80, 14, 0, 0]}],
		[0.22, "s", {"hip": [0, -0.17, 0.02], "turn": [14, 6, 0], "chest": [16, 2, 0], "head": [14, -6, 0], "al": [38, 10, 66, 26, -8, 80, 14, 0, 0], "ar": "keys"}],
		[0.3, "s", {"hip": [0, -0.16, 0.02], "turn": [14, 6, 0], "chest": [16, -2, 0], "head": [14, -6, 0], "al": "keys", "ar": [38, 10, 66, 26, -8, 80, 14, 0, 0]}],
		[0.38, "s", {"hip": [0, -0.17, 0.02], "turn": [14, 6, 0], "chest": [16, 2, 0], "head": [14, -6, 0], "al": [38, 10, 66, 26, -8, 80, 14, 0, 0], "ar": "keys"}],
		[0.52, "o", {"hip": [0, -0.06, 0.0], "turn": [0, 16, 0], "chest": [-6, 12, 0], "head": [0, -20, 0], "al": "over", "ar": "low"}],
		[0.62, "x", {"hip": [0, -0.22, 0.08], "turn": [18, -10, 0], "chest": [18, -10, 0], "head": [-10, 16, 0], "al": [58, 8, 30, 16, -20, 70, 0, 2, 2], "ar": "low", "tail": [16, 0]}],
		[0.9, "s", {"hip": [0, -0.16, 0.06], "turn": [12, -6, 0], "chest": [10, -6, 0], "head": [-10, 10, 6], "al": [58, 8, 34, 16, -20, 70, 0, 2, 2], "ar": "low"}],
		[1.25, "s", {}]]}
	m.guard = {"len": 0.34, "keys": [
		[0.16, "o", {"hip": [0, -0.3, -0.08], "turn": [18, 34, 0], "chest": [20, 14, 0], "head": [10, -40, 0], "al": "guard", "ar": [84, 0, 84, 50, 0, 40, 0, 12, 0], "fl": [0.08, 0, -0.26, 0, 36], "fr": [-0.07, 0, 0.16, 0, -6]}],
		[0.34, "s", {"hip": [0, -0.26, -0.07], "turn": [16, 32, 0], "chest": [18, 14, 0], "head": [8, -38, 0], "al": "guard", "ar": [82, 0, 84, 50, 0, 40, 0, 12, 0], "fl": [0.08, 0, -0.26, 0, 36], "fr": [-0.07, 0, 0.16, 0, -6]}]]}
	m.block = _block(m.guard, 10.0)
	m.revive = _revive([[0.72, "s", {"hip": [0, -0.1, 0.0], "turn": [6, 0, 0], "chest": [12, 0, 0], "head": [24, 0, 6], "al": "limp", "ar": "brow", "tail": [6, 0]}],
		[1.02, "b", {"hip": [0, -0.08, 0.0], "turn": [4, 10, 0], "chest": [0, 4, 0], "head": [-6, -10, 0], "al": "guard", "ar": "low"}]])
	# Relief first: paws on his knees, breathing. Then one fist, not very high.
	m.win = {"len": 3.4, "loop": 1.8, "keys": [
		[0.35, "s", {"hip": [0, -0.2, -0.08], "turn": [40, 0, 0], "chest": [22, 0, 0], "head": [10, 0, 0], "al": [26, 14, 14, 8, 20, 60, 0, 0, 1], "ar": [26, 14, 14, 8, 20, 60, 0, 0, 1], "fl": [0.07, 0, 0, 0, 12], "fr": [-0.07, 0, 0, 0, -12], "tail": [0, 0]}],
		[1.05, "s", {"hip": [0, -0.17, -0.08], "turn": [36, 0, 0], "chest": [16, 0, 0], "head": [-6, 0, 0], "al": [26, 14, 14, 8, 20, 60, 0, 0, 1], "ar": [26, 14, 14, 8, 20, 60, 0, 0, 1], "fl": [0.07, 0, 0, 0, 12], "fr": [-0.07, 0, 0, 0, -12], "tail": [0, 0]}],
		[1.8, "b", {"hip": [0, -0.02, 0], "turn": [0, 0, 0], "chest": [-6, -6, 0], "head": [-6, 6, 6], "al": "fist", "ar": "low", "fl": [0.05, 0, 0, 0, 12], "fr": [-0.05, 0, 0, 0, -12], "tail": [0, 8]}],
		[2.2, "s", {"hip": [0, -0.07, 0], "turn": [2, 0, 0], "chest": [2, -2, 0], "head": [2, 6, 8], "al": [92, 24, 82, 10, 0, 0, 0, 4, 0], "ar": "low", "fl": [0.05, 0, 0, 0, 12], "fr": [-0.05, 0, 0, 0, -12], "tail": [0, 0]}],
		[2.6, "b", {"hip": [0, -0.02, 0], "turn": [0, 0, 0], "chest": [-6, -6, 0], "head": [-6, 6, 6], "al": [118, 24, 66, 10, 0, 0, 0, 10, 0], "ar": "low", "fl": [0.05, 0, 0, 0, 12], "fr": [-0.05, 0, 0, 0, -12], "tail": [0, -8]}],
		[3.4, "s", {"hip": [0, -0.02, 0], "turn": [0, 0, 0], "chest": [-6, -6, 0], "head": [-6, 6, 6], "al": "fist", "ar": "low", "fl": [0.05, 0, 0, 0, 12], "fr": [-0.05, 0, 0, 0, -12], "tail": [0, 8]}]]}
	return m

# ---------------------------------------------------------------- Draper: one paw, and never the scarf's

static func _draper() -> Dictionary:
	var m := _taken(-1.0, "wide", "scarf")
	m.ko = _ko(1.0, 1.3, 0.05, [70, 20, 30, 10, 20, 40, 0, 0, 1], "scarf")
	# A slap with the back of it, from the far shoulder.
	m.attack = _move(0.44, [0.16, 0.34], 0.12, 0.76, [
		[0.16, "o", {"hip": [0, -0.16, -0.12], "turn": [-2, -72, 0], "chest": [4, -40, 0], "head": [0, 98, -6], "al": "across", "tail": [-14, -20]}],
		[0.28, "s", {"hip": [0, -0.02, 0.08], "turn": [6, -66, 0], "chest": [4, -40, 0], "head": [-4, 92, -6], "al": "across", "fl": [0.0, 0.14, 0.42, -26, 4], "fr": [-0.02, 0.07, -0.34, 46, -50], "tail": [-22, 0]}],
		[0.36, "s", {"hip": [0, -0.16, 0.16], "turn": [4, -48, 0], "chest": [4, -26, 0], "head": [-2, 66, -4], "al": [72, 10, 40, 50, 0, 40, 6, 6, 0], "fl": [0.0, 0, 0.36, 0, 8], "fr": [-0.02, 0, -0.3, 22, -60]}],
		[0.44, "x", {"hip": [0.02, -0.15, 0.24], "turn": [0, 6, 0], "chest": [-4, 26, 0], "head": [0, -26, 6], "al": "whip", "fl": [0.0, 0, 0.36, 0, 12], "fr": [-0.02, 0.03, -0.28, 40, -40], "tail": [-10, 24]}],
		[0.62, "o", {"hip": [0.02, -0.14, 0.22], "turn": [-4, 14, 0], "chest": [-8, 34, 0], "head": [2, -40, 10], "al": [40, 86, 10, 0, 0, 40, 0, 4, 1], "fl": [0.0, 0, 0.36, 0, 12], "fr": [-0.02, 0.03, -0.28, 40, -40], "tail": [4, 28]}],
	], {"trail": [["hand_l", 0.34, 0.54]]})
	# A long, low lunge behind one finger: there. That's the problem.
	m.skill = _move(0.52, [0.22, 0.4], 0.08, 0.86, [
		[0.22, "o", {"hip": [0, -0.05, -0.16], "turn": [-6, -58, 0], "chest": [-8, -20, 0], "head": [4, 74, -8], "al": [40, 30, 120, 20, -40, 60, 0, 8, 2], "tail": [-14, -10]}],
		[0.34, "s", {"hip": [0, -0.08, 0.08], "turn": [4, -62, 0], "chest": [0, -16, 0], "head": [0, 74, -6], "al": [40, 30, 120, 20, -40, 60, 0, 8, 2], "fl": [0.0, 0.14, 0.5, -30, 2], "fr": [0, 0.05, -0.36, 30, -70]}],
		[0.44, "s", {"hip": [0, -0.28, 0.16], "turn": [6, -60, 0], "chest": [2, -14, 0], "head": [0, 70, -6], "al": [60, 14, 70, 14, -20, 60, 0, 10, 2], "fl": [0.0, 0, 0.52, 0, 2], "fr": [0, 0, -0.4, 0, -74]}],
		[0.52, "x", {"hip": [0, -0.33, 0.3], "turn": [12, -66, 0], "chest": [4, -16, 0], "head": [-6, 78, 0], "al": "poke", "fl": [0.0, 0, 0.52, 0, 2], "fr": [0, 0, -0.4, 0, -74], "tail": [-24, 0]}],
		[0.76, "s", {"hip": [0, -0.33, 0.32], "turn": [12, -68, 0], "chest": [4, -16, 0], "head": [-4, 80, -8], "al": "poke", "fl": [0.0, 0, 0.52, 0, 2], "fr": [0, 0, -0.4, 0, -74], "tail": [-10, 6]}],
	], {"trail": [["hand_l", 0.42, 0.56]]})
	# A roundhouse, high, and he doesn't so much as let go of the scarf.
	m.smash = _move(0.62, [0.18, 0.38], 0.12, 1.06, [
		[0.18, "o", {"hip": [0, -0.16, -0.1], "turn": [0, -66, 0], "chest": [2, -26, 0], "head": [0, 84, -6], "al": "ready", "tail": [-14, -20]}],
		[0.3, "s", {"hip": [0, -0.02, 0.06], "turn": [4, -56, 0], "chest": [0, -20, 0], "head": [0, 70, -4], "al": "wide", "fl": [0.0, 0.14, 0.2, -10, 20], "fr": [-0.02, 0.1, -0.26, 46, -50]}],
		[0.46, "s", {"hip": [0.06, -0.12, 0.0], "turn": [-8, 0, -8], "chest": [-8, -30, -4], "head": [4, 30, 8], "al": "wide", "fl": [0.04, 0, 0.06, 0, 50], "fr": [-0.26, 0.44, -0.14, 50, -30], "tail": [-10, -10], "spin": [0, 0, 0]}],
		[0.62, "x", {"hip": [0.06, 0.0, 0.02], "turn": [-20, 66, -34], "chest": [-6, -34, -12], "head": [6, -10, 34], "al": "back", "fl": [0.04, 0, 0.04, 0, 80], "fr": [0.04, 1.12, 0.66, -10, 60], "tail": [-20, 30], "spin": [0, 0, 0]}],
		[0.78, "o", {"hip": [0.05, -0.02, 0.0], "turn": [-14, 104, -24], "chest": [-4, -30, -8], "head": [4, -40, 26], "al": "back", "fl": [0.04, 0, 0.04, 0, 100], "fr": [0.42, 0.9, 0.4, 10, 90], "tail": [-10, 36]}],
		[0.96, "s", {"hip": [0, -0.12, 0], "turn": [0, 10, 0], "chest": [0, 0, 0], "head": [0, -6, 0], "al": "ready", "fl": [0.0, 0, 0.1, 0, 20], "fr": [0.0, 0.08, 0.0, 20, 0]}],
	], {"near": 0.12, "trail": [["foot_r", 0.48, 0.76]]})
	# A pirouette on one paw with the other arm out like a blade.
	m.all = _move(0.7, [0.24, 0.46], 0.14, 1.12, [
		[0.24, "o", {"hip": [0, -0.2, -0.04], "turn": [2, -70, 0], "chest": [4, -36, 0], "head": [0, 90, -4], "al": "across", "tail": [-12, -20]}],
		[0.4, "s", {"hip": [0, 0.0, 0.0], "turn": [0, -10, 0], "chest": [-6, 0, 0], "head": [0, 10, 0], "al": "whip", "fl": [-0.12, 0.08, 0.0, 40, 10], "fr": [-0.04, 0.24, -0.06, 50, -20], "spin": [0, 60, 0]}],
		[0.86, "s", {"hip": [-0.05, 0.05, 0.0], "turn": [-2, 0, 0], "chest": [-10, 0, 0], "head": [-4, 0, 0], "al": "wide", "fl": [-0.19, 0.05, -0.07, 50, 10], "fr": [-0.06, 0.4, 0.04, 60, -40], "tail": [-30, 0], "spin": [0, 690, 0]}],
		[1.0, "o", {"hip": [0, -0.16, 0.02], "turn": [4, -20, 0], "chest": [2, 0, 0], "head": [0, 20, 0], "al": "wide", "fl": [0.0, 0, 0.18, 0, 4], "fr": [0.0, 0, -0.2, 0, -60], "tail": [0, 20], "spin": [0, 720, 0]}],
	], {"reach": 0.6, "spin": [0, 720, 0], "trail": [["hand_l", 0.36, 0.9]]})
	# A bow, with the arm.
	m.help = {"hit": 0.5, "len": 1.3, "keys": [
		[0.22, "o", {"hip": [0, 0.0, -0.02], "turn": [-6, -24, 0], "chest": [-10, 0, 0], "head": [-8, 24, 0], "al": [110, 40, 50, 10, 0, 60, 0, 8, 1]}],
		[0.5, "s", {"hip": [0, -0.16, -0.14], "turn": [34, -10, 0], "chest": [22, 0, 0], "head": [12, 6, 0], "al": [16, 66, 14, 0, 20, -50, 0, 2, 1], "fl": [0.02, 0, 0.26, -14, 4], "fr": [-0.02, 0, -0.14, 0, -50], "tail": [-30, 0]}],
		[0.86, "s", {"hip": [0, -0.15, -0.13], "turn": [32, -10, 0], "chest": [20, 0, 0], "head": [-6, 6, -6], "al": [24, 70, 14, 0, 20, -50, 0, 2, 1], "fl": [0.02, 0, 0.26, -14, 4], "fr": [-0.02, 0, -0.14, 0, -50], "tail": [-20, 0]}],
		[1.3, "s", {}]]}
	m.guard = {"len": 0.34, "keys": [
		[0.16, "o", {"hip": [0, -0.16, -0.16], "turn": [-4, -66, 0], "chest": [2, -16, 0], "head": [6, 78, 0], "al": [76, 14, 78, 40, 10, 90, 0, 8, 1], "fl": [-0.02, 0, 0.2, 0, 2], "fr": [0.0, 0, -0.34, 0, -76]}],
		[0.34, "s", {"hip": [0, -0.13, -0.14], "turn": [-4, -64, 0], "chest": [0, -16, 0], "head": [4, 76, 0], "al": [74, 14, 78, 38, 10, 90, 0, 8, 1], "fl": [-0.02, 0, 0.2, 0, 2], "fr": [0.0, 0, -0.34, 0, -76]}]]}
	m.block = _block(m.guard, -8.0)
	m.revive = _revive([[0.74, "b", {"hip": [0, 0.0, 0.0], "turn": [-4, -20, 0], "chest": [-8, 0, 0], "head": [-8, 20, -8], "al": [110, 30, 90, 40, 0, 0, 0, 6, 1]}],
		[1.04, "s", {"hip": [0, -0.02, 0.0], "turn": [-2, -30, 0], "chest": [-6, 0, 0], "head": [-2, 30, -10], "al": [60, 50, 40, 10, 0, 40, 0, 4, 1]}]])
	# The scarf goes over his shoulder, and then he looks somewhere else.
	m.win = {"len": 3.6, "loop": 1.4, "keys": [
		[0.4, "s", {"hip": [0, -0.05, 0], "turn": [4, -10, 0], "chest": [4, -8, 0], "head": [8, 0, 0], "al": [20, 14, 104, 50, 0, 20, 0, 0, 0], "fl": [0.02, 0, 0.05, 0, 14], "fr": [-0.03, 0, -0.05, 0, -20], "tail": [0, 0]}],
		[0.8, "o", {"hip": [0, 0.0, 0], "turn": [-4, 14, 0], "chest": [-8, 14, 0], "head": [-8, 10, 10], "al": [120, 60, 60, 0, 30, 0, 0, 10, 1], "fl": [0.02, 0, 0.05, 0, 14], "fr": [-0.03, 0, -0.05, 0, -20], "tail": [-10, 0]}],
		[1.4, "s", {"hip": [-0.05, -0.02, 0], "turn": [-2, -22, 4], "chest": [-6, -8, -4], "head": [-8, -14, -8], "al": "hip", "fl": [0.05, 0, 0.08, 0, 24], "fr": [-0.03, 0, -0.05, 0, -20], "tail": [0, 14]}],
		[2.4, "s", {"hip": [-0.05, -0.03, 0], "turn": [-2, -22, 4], "chest": [-5, -8, -4], "head": [-12, -34, -8], "al": "hip", "fl": [0.05, 0, 0.08, 0, 24], "fr": [-0.03, 0, -0.05, 0, -20], "tail": [0, -10]}],
		[3.6, "s", {"hip": [-0.05, -0.02, 0], "turn": [-2, -22, 4], "chest": [-6, -8, -4], "head": [-8, -14, -8], "al": "hip", "fl": [0.05, 0, 0.08, 0, 24], "fr": [-0.03, 0, -0.05, 0, -20], "tail": [0, 14]}]]}
	return m
