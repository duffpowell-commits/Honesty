# Fox locomotion

How the four cast foxes (Vig, Blitzo, Torque, Claude) move on their own feet in Slop Wars, and how a
scene tells them what to do. Three layers, each usable on its own:

| Layer | File | Job |
|---|---|---|
| Gait | `fox_gait.gd`, `cast/gait/<fox>.res` | Baked clips on the cast rig: Walk, Run, TurnL/TurnR, Settle (plus the GLB's Idle and Celebrate). Rebake: `tools/bake_fox_gait.gd`. |
| Mover | `fox_mover.gd` (FoxMover) | One fox. Walks, runs, turns on the spot, stops, emotes. Keeps every grounded paw planted (toe lock, two-bone IK, floor clamp). |
| Crew | `fox_crew.gd` (FoxCrew) | The cast on one floor, driven by name with named marks and cue lists. Stops foxes walking into each other. |

`fox_floor.gd` is the one place the game uses it today: the strip of floor under the desk's night-shift
painting. `walk_test.tscn` is the bench scene the walk tests use.

## Mover (one fox)

```gdscript
var m := FoxMover.new()
add_child(m)
m.setup(preload("res://cast/vig.glb").instantiate(), preload("res://cast/gait/vig.res"))
m.go_to(Vector3(1, 0, 0.5), 0.0)        # walk there, end facing +z (yaw 0)
m.follow([a, b, c], PI)                 # path; gentle corners are cut, sharp ones stop and turn
m.face_to(PI / 2)                       # turn on the spot
m.emote("Celebrate")                    # plays once, then emote_finished
m.stop()                                # brakes where it is
m.snap_to(point, yaw)                   # no walk (reload, reduced motion)
m.hurry = true                          # run the long legs
```

- States (`m.state()`): `idle`, `walk`, `run`, `turn`, `settle`, `emote`. `m.busy()` is true until it stands still.
- Signals: `arrived` (on the last point, facing the asked way), `emote_finished`.
- Speeds: walk 0.625 m/s, run 1.55 m/s, turn 90 deg/s. Tuning is on the `@export`s at the top of the file.
- Stops land in phase (the last strides stretch a little) so most stops need no settle step. A heading
  change bigger than `stop_to_turn` (28 deg) stops the fox and turns it on the spot, so paws never skate.

## Crew (the cast, by name)

```gdscript
var crew := FoxCrew.new()
add_child(crew)
crew.add_fox("torque", preload("res://cast/torque.glb"), preload("res://cast/gait/torque.res"), "home_torque")
crew.set_mark("work", Vector3(0, 0, 0.95), 0.0)
crew.set_route("vig", "work", ["lane_vig"])          # "go work" passes through a lane first
crew.cue("torque", [["go", "work"], ["emote", "Celebrate"]])
crew.home("torque")                                   # back to home_torque
crew.home_all()
crew.place_all_home()                                 # snap, no walk
```

Cue commands run in order:

| Command | Does |
|---|---|
| `["go", mark]` | walk to a mark (through its route, if one is set) and face the mark's yaw |
| `["path", [mark, ...]]` | walk through marks in order |
| `["face", yaw]` | turn on the spot |
| `["emote", clip]` | play a clip once (waits for the fox to stand first) |
| `["wait", seconds]` | stand |
| `["place", mark]` | snap, no walk |
| `["hurry", true/false]` | run long legs from here on |

- A new cue replaces what the fox had left. A fox mid-walk brakes first, a fox mid-emote finishes it.
- Marks are held by one fox at a time. A fox sent to a held mark sends the holder home and waits until
  it is `CLEAR` (1.15 m) away. Any other fox closer than `BODY` (0.7 m) on the way also makes it wait.
- `crew.reduced = true` lands every cue at once, standing, with no emote (reduced motion).
- `crew.busy()`, `crew.where(fox)`, `crew.holder(mark)`; signal `settled` when everyone stands still.
- `auto_drive` steps the crew from its own `_process`; turn it off and call `crew.step(delta)` to drive it
  yourself (the floor and the tests do).
- Slow frames: `step(delta)` cuts a frame into steps of at most `MAX_STEP` (1/30 s), so a walk still arrives
  on a slow phone or a software-rendered browser. Past `MAX_FRAME` (0.5 s) a frame only moves the foxes
  0.5 s on, so they play slower. Before this (a3500a7) a 10 fps frame rate left a job's walk going for
  good, and the floor kept redrawing every frame.
- Watchdog: busy for `STUCK_AFTER` (30 s on the clock) without a break, `land_all()` puts every fox where
  its cue ends, standing. Taps never wait on the foxes either way.

## The desk floor (in play)

`desk.gd` adds a `FoxFloor` under the patty cards when `show_foxes` is on (default): 230 px tall
upright, 160 px sideways (`FLOOR_TALL`, `FLOOR_WIDE`). Sideways, the patty cards and the floor sit right
under the title and the objective follows, so both stay above the fold at 844x390. It only shows what
the desk already decided: it reads nothing back into the game and saves nothing.

| Desk moment | Foxes |
|---|---|
| First look at a fresh shift (turn 0, not the finale, motion on) | all four walk on from both sides to their spots |
| A valid job press (shift or finale) | that job's fox steps up to the amber work mark; the last worker goes home |
| The pass beat (Torque verifies both proofs) / restored finale | Torque celebrates on the mark |
| Coffee, replay, start of the finale | everyone goes home |
| Release shipped | the floor hides for the SHIPPED report |
| Reload | the crew stands on its spots (who was on the mark is not saved) |

Floor API: `work(i, cheer)`, `cheer(i)`, `all_home()`, `settle_home()`, `walk_in()`, `busy()`,
`set_reduced(on)`; `i` is 0 Vig, 1 Blitzo, 2 Torque, 3 Claude.

The camera sees at least 3 m of floor top to bottom and 5.4 m across (8.4 m before Dec 10, which zoomed
the upright floor out); the wings the crew walks on from
are placed just past the panel's edge for whatever width the layout gives it.

## Cost

- CPU: four foxes (clips, toe locks, IK) about 0.11-0.12 ms a frame headless.
- Rendering: the floor's own viewport redraws every frame only while a fox moves, at 15 fps while they
  stand, once under reduced motion, and not at all off screen. On the sandbox's software renderer
  (llvmpipe) a 540x960 desk frame went from 9.3 ms to 15.8 ms while all four walked. Not measured on a phone.

## Tests

- `godot --headless --path . --script res://tests/fox_walk_tests.gd` -> `FOX WALK PASS` (37 checks: gait, mover, paws, frame rates).
- `godot --headless --path . --script res://tests/fox_crew_tests.gd` -> `FOX CREW PASS` (crew commands, held marks,
  reduced motion, the desk in play, no clipping, paw slide, chapter flow unchanged, save/reload, slow frames,
  Verify with nothing to sign, the watchdog, cost).

## Known gaps

- The worker on the mark is not saved; after a reload everyone stands home.
- Upright, the floor adds 230 px to the desk column: at 390x844 the Claude, coffee, phone and map
  buttons sit below the fold (scroll). Sideways, the objective text sits below the fold.
- No busy marker: taps are never held while the foxes move, so the desk shows none.
- Foxes never turn their heads or react to each other; emotes are only the GLB's Celebrate.
