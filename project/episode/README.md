# Total Foxup: We Come in Peace (Probably)

The prologue: one morning at 3i'd Fox Studios, and the campaign's lesson. Its four incidents are **the campaign's own
fights** (Duff, Dec 30: "make the prolog scenario more like the campaign", "I want it to explain the combat and introduce
the foxes for the main campaign"): the same arena, buttons, enemies and rules, with a tip at each new thing. They were
four puzzles with rules of their own until then.

## Running order

| Beat | What happens | Where |
| --- | --- | --- |
| 1 | Duff asks for the first burger for Wash, Rinse, Regret. Claude prints it on a printer he "fixed" and never checked, and the cabinet blows open | `episode.gd` `opening()` |
| 2 | **Duff's burger**: two gray patties, one raw. Look, mark, serve. Nothing to lose | `lunch()` |
| 3 | The build board checked the rest of Duff's game. Everything passes in 0.0 seconds | `greenlight()` |
| 4 | **False Green.** Meet Torque. Two Flaky Tests, then False Green himself | `fights.gd` "green" |
| 5 | The rejected-assets drawer produces the Drift Hydra | `belch()` |
| 6 | **Drift Hydra.** Meet Claude, who drops out for three rounds and comes back as Fable | "drift" |
| 7 | "Apparently I have an upgrade." Then everything told "after lunch" crawls out of the drawer | `fable_returns()`, `pileup()` |
| 8 | **Backlog.** Meet Blitzo. Three Ticket Ticks, then the Backlog Brute with one more | "backlog" |
| 9 | The printer has read the closed tickets and printed a roadmap | `creep_rises()` |
| 10 | **Scope Creep.** Meet Vig, and Draper, who holds the Harness | "scope" |
| 11 | The crew ships it: one tap on SHIP IT. The SHIPPED card, the cleanup, the QA label | `finish()`, `ending()` |

## What each fight teaches

| Fight | The new thing | Who it introduces |
| --- | --- | --- |
| False Green | A weak spot knocks an enemy down and gives One More; all of them down is SHIP IT. Then Scan finds a weak spot, and a boss takes three hits on it to go down | Torque |
| Drift Hydra | Health: Patch and Coffee. A fox who is OFFLINE, and what Fable's Diagnostic Sweep does to a whole room | Claude |
| Backlog | One More again and again, and Baton Pass to the fox whose blow they hate | Blitzo |
| Scope Creep | Guard when an enemy winds up, and what the Harness warns of | Vig, Draper |

`fights.gd` holds the waves, how strong each enemy is here, and every tip (`tip()`): a tip shows the first few times it
matters (`OFTEN`) and names the button to press. Doing only what the tips say wins every fight, on the very dice a
player is dealt (`seed_for()`); `tests/episode_fights_tests.gd` plays them. A fox's intro card comes up the first time he
is needed (`bout.gd` `meet()`). After a loss: try again, or Safe Mode. Between waves the crew keeps what health it has,
less a breather (`rest()`).

**Duff's burger comes first** (Duff, Dec 22: "Lunch shouldn't be that hard", and it has to come out of what he
asked for). Three taps, each with its reason said first and its result shown after. The patties go back to gray once
Torque has looked, so the grill lines are the only thing that tells them apart when the printer turns the signs over
and swaps them (`stage.gd` `lunch()`, `shuffle_table()`). The last tap is on the burger itself (`hud.gd` `_spots()`);
the raw one costs nothing, Torque just stops you. `stats.lunch` says how many taps are done, so a save comes back to
the next one. The timing is Blitzo's (Nexus, Dec 22): a second of silence before the cabinet blows, the lines left to
settle before the spin, the empty place on the plate before "What raw one?"

The **play clock** counts two things while a run is under way: the whole run, and the part of it
spent at the controls (an incident's turns and the release; not scenes, cards, the menu or the
title). Both are kept in the save and shown on the SHIPPED card ("At the controls: 16:40 of
24:10"), so the length of a play is read off the build, not estimated.

## Files

- `fights.gd`: the four fights and their tips, on the campaign's rules (`campaign/battle_core.gd`). No nodes.
- `bout.gd`: puts the campaign's fight screen (`campaign/arena.gd`, `campaign/battle_view.gd`) over the room, and the
  intro cards.
- `props.gd`: what stands in the room for each incident: the board's lights, the Hydra's heads, the tray, the tickets.
- `stage.gd`: the office, the cast on the `fox_walk` crew, cabinet, patties, build board, enemies in the room, cameras.
- `acting.gd`: gestures and faces layered over the walk clips.
- `wardrobe.gd`: the shoulder patches, the Fable suit, the Hydra's off-model heads.
- `hud.gd`: the room's buttons and readouts, the title, the menu.
- `episode.gd`: who says what, when; saving; retry.
- `kit.gd`: small helpers for boxes, signs and pictures.

Saves go to `user://episode_v1.cfg`; a fight saves which wave it is at. A save from the puzzle version still loads: an
incident it had won stays won, and one it was in the middle of starts again as a fight.

## Checks

From `project/`: `tools/episode_checks.sh`. It runs the fights' rules, leaving and continuing at every moment, a
malformed save, the opening's framing and taps, then the touch runs: real taps on the real buttons, at 844x390 and
390x844, each with its own save file.

- `win` does only what the tips say, from New game to the SHIPPED card, and must win.
- `lose` loses every incident's last wave once, and tries again, once in Safe Mode.
- `odd` leaves Duff's burger halfway and comes back to it, then serves the raw one first.
- `resume` leaves in the middle of three fights; Continue comes back to that wave.
- `menu` leaves for the title from the menu, then restarts an incident.

`tests/episode_board.gd` looks at the build board's words, `tests/episode_settings.gd` at the switches.

## Where everything on screen comes from (for the jam logbook)

| Thing | Source |
| --- | --- |
| Vig, Blitzo, Torque, Claude | The studio's approved cast models in `cast/` (as in the prototype) |
| Fable | Claude's own model, recoloured and dressed in code (`wardrobe.gd`). The separate Fable master on the studio drive was not used: it was too large to fetch into this build |
| Drift Hydra, Scope Creep, False Green | The campaign's own enemies (`foes/README.md`), built in code: `stage.gd` stands them in the room. The Hydra's hanging emblem (`art/drift_emblem.png`) is a deliberately wrong logo drawn for this episode, and appears nowhere else. The earlier delivered models stay in `episode/bosses/`, out of the export |
| Cabinet, printer, table, patties, signs, build board, IN tray, the Creep's cards, the mess | `sets/play.glb`, built and painted from code (`tools/sets/play.py`) |
| Ticket Tick, Focus Leech, Backlog Brute | The campaign's own enemies (`foes/README.md`), built in code. The earlier delivered models stay in `episode/mobs/`, out of the export |
| Office and desks | `sets/prologue.glb`, built and painted from code (`tools/sets/prologue.py`) |
| Studio logo | `art/splash_logo.png`, the studio's splash art, unaltered |
| Fonts | DejaVu, Lato, GNU FreeFont (notices in `/notices`) |
| Sound and music | Synthesised from arithmetic by `tools/make_episode_audio.py`. No samples, no recordings, no voices |
| Words, rules, staging, code | Written for this episode with AI assistance, directed and accepted by the studio owner |

Engine: Godot 4.8, Compatibility renderer, GDScript only.

## Known gaps

- Nobody has timed a person playing it. The SHIPPED card shows both readings of the clock for the play just made.
- Not measured on a phone since the fights became the campaign's; the campaign's own fights run on one.
- The game's saves stay in the folder the old name made: `project.godot` pins it, and `tests/save_folder_tests.gd` checks
  the pin.
