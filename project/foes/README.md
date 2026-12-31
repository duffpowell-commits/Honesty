# Enemies

All 29 enemies in the campaign, and the five the prologue shares with it, built from code by `tools/foes/`
(Blender run from Python). No downloaded, bought or generated models and no credits: every shape, label and
eye is made there, on the same kit that built the studio (`tools/sets/setlib.py`). The one exception is Fable
(Unsupervised), who wears the game's own Fable model in colder colours, because being the same fox is the point.

The idea: they are the studio's own things, gone bad. Same wood, brass, cloth, paper and paint as the room.

| Enemy | What it is | The habit |
| --- | --- | --- |
| Ticket Tick | A roll of tickets with a staple remover for a mouth | Tickets that breed |
| Focus Leech | A leech living in a water cooler full of your notes | Drinks the brief |
| Backlog Brute | Three tickets in a coat, on an office chair | The prologue's own joke |
| Flaky Test | A sign on a spring that keeps flipping PASS and FAIL | Same code, two answers |
| Lint Gremlin | A ball of fluff with a loupe and a giant red pencil | Nitpicks |
| Auto-Approve | A jack-in-the-box with one thumb, up | Only knows yes. Knocked down, it's thumbs down |
| Hallucinoid | A crystal ball in velvet, seven fingers a hand | Sees things |
| Fake Citation | A book in a stick-on nose and moustache | [1] see [2], [2] see [1] |
| Vanity Metric | A peacock whose tail is a chart that only goes up | Looks in a mirror that says 10/10 |
| Dark Pattern | An anglerfish; the lure is a pink YES! button | "no thanks" is in small print on its tongue |
| Merge Conflict | `<` and `>` as two jaws on one pair of trousers | MINE, THEIRS |
| Orphan Commit | A small hooded commit with a broken chain | PARENT: none |
| Rogue Agent | A camera in a trench coat, leash cut | PERMISSIONS: ALL OF THEM |
| Infinite Loop | A caterpillar eating its tail | `while (true) {` |
| False Green | A red lamp with a tin of green paint | Its back still says FAILED |
| Drift Hydra | A copier with five foxes, each a copy of the last | 3 EYED FAX STUDI0S |
| Scope Creep | A cabinet that grew a cabinet, a telescope and the kitchen sink | AND ALSO |
| Rebase Wyrm | A dragon of history books bound out of order | HISTORY, tidied up |
| Fable (Unsupervised) | The same fox, four more hands | REVIEW: SKIPPED |
| Greenlight | A signal with three greens | NOT WIRED TO ANYTHING |
| Rubberstamp | A clerk who is the stamp | The rubber says APPROVED, UNREAD |
| Confidence | A gauge stuck at 100% | LAST CALIBRATED: NEVER. Shrinks when it loses |
| Citation | An owl feathered in footnotes | Source: me |
| Metric | A counter in a pinstripe suit, a chart for hair | OF WHAT? |
| Maximus | A gladiator in a notification bell | Every slider at MAX but FUN |
| Forcepush | A ram behind two door plates | PUSH --force |
| Squash | A book press | ONE TIDY LINE |
| Autopilot | A captain with an instrument for a face | CHECKLIST: none required |
| The Loop | A ring with an empty chair in the middle | Nobody in it |

## How it works

- `<id>.glb`: one skinned mesh (so one draw call), a small skeleton and six clips: `idle`, `attack`, `cast`, `hit`,
  `down`, `ko`. `<id>.webp`: its picture, with folds and worn edges baked in, not light: the room's lights do that.
  `foe.gdshader` is matt, opens the darks and puts lamplight on the edges, so nothing sinks into the rug.
- `campaign/foe.gd` plays them. An attack lands at 0.34 s and a cast at 0.38 s, because the arena's hits do.
- `moves.gd` has the rest of what they do, written in code on the same bones (Duff, Dec 30: the combat animation review):
  a second blow for each of them, and a wind-up that holds, letting go of it, taking a heavy or a light one, soaking one
  up, shutting itself up tight, getting up, being finished where it lies, and gloating. `Moves.blow()` says which of its
  two blows shows a move. All of it lands when the first six did.
- `reach.gd` (written by `tools/foe_reach.gd`; run it again when a blow changes): how far each blow gets, so that the
  arena stops the enemy where it touches. `tests/foe_moves_tests.gd` checks that it does, on every one of them.
- `foes/table.gd` (written by `tools/foes/index.py`): heights and eye levels. `Foe.SIZE` makes them all bigger.
- `Arena.FOE_ROOM` is how much room each has in the ring: a big one comes in a little smaller when two or three share it.
- They are finished all the way round; several keep a joke on their backs.
- `portraits/`: the enemies who talk, taken from their own models by `tools/foe_portraits.gd`.
- `tests/campaign_foes.gd` checks every enemy: model, clips, budgets, feet on the floor, and the arena's calls.

Rebuild with `tools/foes/build.sh [id ...]`, then look with `tools/look_enemies.gd`, or in a fight with `tools/look_foe_fight.gd`.
