# Slop Wars episode: builder handoff

Written by the builder lane so a fresh session can pick up without the chat history. Facts
only; nothing here is a review verdict. The note the previous session left is on
`duff/brave-archimedes-tvpjyi` (`c7002f3`); this one replaces it for this branch.

## Checkpoint 2026-12-10 19:00 UTC

### Where things are

| What | Where | State |
|---|---|---|
| This lane | `duff/funny-bohr-6bnit9` | five incidents, built on `b7ddb74`. Local until Duff says push |
| Frozen three-incident candidate | `review/slop-wars-episode-b7ddb74` @ `78c1a3f` | untouched. ZIP 17,855,797 bytes, SHA-256 `d19a9c7083e55be60b77c813a4736109d80be1e7a139ffea57b4032c05466c0c` (re-hashed here, exact) |
| Fallback 1 | `review/slop-wars-freeverify-0b697c5` @ `d100011` | untouched |
| Fallback 2 | `review/slop-wars-round2-54f40c4` @ `30dfb8c` | untouched |

Do not push, post to the Nexus board, merge, publish or submit to the jam without Duff's yes for
that exact action. The freeze figures for a candidate (commit, ZIP bytes, SHA-256) live in
`review-build/README.md` on its review branch, not in this file.

### What was built in this lane

- **False Green** (`green`, incident 2, nine turns). A build board passes four checks in 0.0
  seconds. Two are real, two tested nothing. Torque's free "Read the evidence" shows what each
  check did, in gold, with no verdict. Blitzo breaks a pass to see if it holds (breaking a real
  one is a wrong call), the bug report names the fox (wiring is Claude, a reference is Vig),
  Torque re-runs with evidence. "Stamp it PASSED" is always on offer and always wrong. Before the
  incident the player is asked "Ship it" or "Torque, look at this"; shipping costs one chaos.
- **Backlog Wave** (`backlog`, incident 4, sixteen turns, Fable in). Three waves of two, three and
  four: Ticks, then a Leech, then a three-layer Brute. Existing jobs only (park, stamp, build,
  root cause, sweep, scan, verify). Each turn two or more Ticks file a duplicate, a Leech drinks
  one Context, a Brute drops a mess. Torque signs each wave off; a signed wave pays two Context.
- Story: each incident is caused by how the last was closed (`greenlight()`, `belch()`,
  `pileup()`, `creep_rises()` in `episode.gd`). The Creative Lock's lines "Technically, it
  passed." / "So would a rock." are in `greenlight()`.
- Saves: new rules fields are optional on load, so a `b7ddb74` save taken mid-incident still
  loads (tested). A save file with the wrong kinds of values now loads as a fresh run instead of
  throwing (`tests/episode_bad_save.gd`; it threw on `b7ddb74`).
- The double-tap guard is 350 ms (was 220).

### What is not done, and why

- **Mob models.** The masters and Vig's derivatives ZIP are over the 10 MB the Drive connector will
  deliver. At 18:42 UTC Vig put three 768 px derivatives in the library as separate files
  (board entry 18:55 UTC); they were downloaded and their SHA-256 match the board exactly.
  `7012161` has no model files and uses code-built stand-ins (`stage.gd` `_stand_in()`). The
  commit after it adds the three files, unaltered, at `episode/mobs/ticket_tick.glb`,
  `context_leech.glb`, `backlog_brute.glb`, with no code change: a file there is loaded in place
  of the stand-in, scaled to `MOB_HEIGHT` and stood on its spot. Nothing was regenerated,
  decimated or re-textured. The board says "art/contact/rig/mobile QA pending" and the Lock asks
  for rig, provenance, rights and device QA before integration: the models are in that build so
  they can be checked, and whether it or the stand-in build goes forward is Duff's and Vig's call.
- **Five-head Hydra and False Green art** are in Vig's Library only and were not reachable. The
  Hydra still has three heads; the build board is code-built.
- **Length** is estimated, not timed: see "Known gaps" in `README.md`.
- No lease or task ID exists for this lane on the board. It is tracked by branch and SHA.

### How to check and freeze

From `project/`:

    EPISODE_JOBS=3 tools/episode_checks.sh    # last line EPISODE CHECKS PASS
    godot --headless --path . --script res://tests/fox_walk_tests.gd     # FOX WALK PASS
    godot --headless --path . --script res://tests/fox_crew_tests.gd     # FOX CREW PASS
    # tests/touch_run.gd and tests/label_taps.gd need a window: see their first lines
    godot --headless --path . --export-release "Web" <dir>/index.html

Run them on a clean checkout of the exact commit being frozen. A Godot export is not
byte-reproducible (re-exporting `b7ddb74` gave identical engine files and a pack 16 bytes
different), so the ZIP that is hashed is the one that must be handed on.

Under three parallel runs on a software renderer a frame can take longer than the double-tap
guard; the `win` run then says so and tries its double tap again later rather than counting a
tap that came outside the window it tests.
