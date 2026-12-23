# Places

Every room and place in the campaign and the prologue, built from code by `tools/sets/` (Blender run from
Python). No downloaded, bought or generated models: every shape, paper, sign and screen is made there.
The light is baked into the textures and drawn unshaded, so a place is a few meshes and one or two textures.

| File | Where it shows |
| --- | --- |
| `office` | The studio: campaign title, studio days, arc outros, finale and **every fight** |
| `prologue` | The same studio on the prologue's smaller stage |
| `play` | The prologue's own things, the ones that move or get tapped: cabinet and drawers, printer, table, patties, signs, build board, IN tray, tickets, the mess. One node each, one texture (`episode/stage.gd` `_prop`) |
| `pipeline`, `archive`, `dashboard`, `history`, `foundry` | Arcs 1 to 5: story scenes and the field map, never a fight |

Every painted surface gets the same brush work (`tools/sets/setlib.py` `worn()`): strokes, light rubbed off the edges,
dark in the corners, so the room holds up beside the foxes.

`place.gd` loads one. `campaign/arena.gd` picks it: `go_studio(won, arc_color)` and `go_arc(arc)`.

## Whose things are whose

| Fox | Things | Why |
| --- | --- | --- |
| Vig | Longcase clock stopped five short of SHIP, with a compass for a weight; the release button under a brass cage, DON'T TOUCH IT; a schedule whose bars have all been moved right and whose SHIP line hasn't; square stacks, wing chair, compass in the floor | Unhurried, owns the deadline, says "don't touch it" a lot and means it |
| Blitzo | A stamp taller than he is, on its own ink pad; three more on the wall; stamped papers up the plaster; red paw prints across the floor and straight up the wall; a heavy bag sewn as a bug; a tower of tape; a chair on its back | Can't stand still; the biggest stamp in the building and the tape to match |
| Torque | Evidence board with string, all of it leading to a 0.0 s test run; one green light in a vice under a glass bigger than his head; a listening dish with his headphones on it; CASE CLOSED? boxes; numbered markers on the floor | Ears like radar dishes; reads the evidence before anyone stamps anything |
| Claude | A bench whose fourth leg is books, a jack and a clamp; a lamp fixed with a lamp; HOUR 14; IT WORKS DON'T BREATHE; a mug pyramid; the bed he won't use; rubber ducks | Fixes it in one line, then fixes the line |
| Draper | Dress form in his scarf, more scarf over the window; KE RN on the drafting table, marked NO; LESS; a mirror Blitzo has stamped; one Old Fashioned | Art director, mostly a scarf passing the window, opinions about your kerning |
| Everyone | The cabinet nobody built, chained and labelled QA: WORKING AS INTENDED; the printer still printing; three brass hooks marked LINT, GUARD, BUDGET; coffee AT OWN RISK; DAYS SINCE THE LAST INCIDENT 0; Duff's couch, blanket and controller; a shelf with one trophy per arc won | |

In the arcs the crew has a camp behind it, screen left, with one thing from each fox and Draper's scarf as the flag.

## Rules

- The fight is on the big round rug in the middle of the studio: the enemies inside the brass line, a fox at each
  corner outside it (`arena.gd` `FIGHT`, `RING_SPOTS`, `FOE_SPOTS`; the rug is `RING_Z` in `tools/sets/office.py`).
- Nothing stands where the fight does (`tests/campaign_places.gd` checks the floor and the budgets).
- Warm wood, off-white, charcoal and brass for furniture; a fox's colour goes on small things only.
- Rebuild with `tools/sets/build.sh [set]`. After a rebuild, look at `tests/campaign_stills.gd`'s pictures.
