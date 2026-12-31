extends RefCounted
## What stands in the room for each incident, for stage.gd to show: the build board's four lights, the Hydra's heads, what
## crawled out of the drawer, the printer's tickets. The fights themselves are fights.gd's.

const VIG := 0
const BLITZO := 1
const TORQUE := 2
const CLAUDE := 3
const TRAY := 3            # tickets the tray shows
## Four passes on the build board. The fake ones tested nothing.
const CHECKS := [
	{"name": "Duff’s burger", "fake": false, "fox": -1, "evidence": "12 checks ran", "detail": "12 checks ran, on one burger.", "bug": ""},
	{"name": "Save button", "fake": true, "fox": CLAUDE, "evidence": "0 checks ran", "detail": "0 checks ran. All of them passed.", "bug": "never wired up"},
	{"name": "Studio logo", "fake": true, "fox": VIG, "evidence": "Matched itself", "detail": "Compared the logo to itself. A match.", "bug": "no real reference"},
	{"name": "Lunch", "fake": false, "fox": -1, "evidence": "Blitzo ate one", "detail": "Blitzo ate the raw one. Blitzo is fine.", "bug": ""},
]
const HEADS := [
	{"name": "Logo Drift", "hint": "Wrong emblem. Three slit eyes.", "fox": VIG, "needs": "the real reference: Vig"},
	{"name": "Button Drift", "hint": "SAVE quits. QUIT saves.", "fox": CLAUDE, "needs": "rewiring: Claude"},
	{"name": "Green Drift", "hint": "Passes everything. Tested nothing.", "fox": BLITZO, "needs": "a real bug report: Blitzo"},
]
const TICKETS := {
	"credits": {"title": "Credits line missing", "must": true, "short": "credits"},
	"savequit": {"title": "SAVE button says QUIT", "must": true, "short": "save button"},
	"labels": {"title": "Patty labels: RAW / COOKED", "must": true, "short": "patty labels"},
	"stapler": {"title": "Multiplayer stapler", "must": false, "short": "stapler"},
	"matchmaking": {"title": "Stapler matchmaking", "must": false, "short": "matchmaking"},
	"biglogo": {"title": "Make the logo bigger", "must": false, "short": "bigger logo"},
	"battlepass": {"title": "Coffee machine battle pass", "must": false, "short": "battle pass"},
	"darkmode": {"title": "Dark mode for the cabinet", "must": false, "short": "dark mode"},
	"onemore": {"title": "One more thing…", "must": false, "short": "one more thing"},
}
const SCOPE_TRAY := ["stapler", "credits", "matchmaking"]
const SCOPE_DECK := ["savequit", "biglogo", "battlepass", "labels", "darkmode", "onemore"]


var heads: Array = []      # one per HEADS: {state, tape, splits}
var mobs: Array = []       # what is on the floor: {id, kind, size}
var tray: Array = []       # ticket ids waiting, oldest first; the first TRAY are on the tray
var deck: Array = []       # ticket ids the printer hasn't printed yet
var known: Array = []      # ticket ids somebody has read

func _init(enc := "") -> void:
	for h in HEADS.size():
		heads.append({"state": "drift", "tape": 0, "splits": 0})
	if enc == "backlog":
		for id in 3:
			mobs.append({"id": id + 1, "kind": "tick", "size": 1})
	tray = SCOPE_TRAY.duplicate()
	deck = SCOPE_DECK.duplicate()

func visible_tray() -> Array:
	return tray.slice(0, TRAY)
