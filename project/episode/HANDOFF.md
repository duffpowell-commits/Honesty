# Slop Wars episode: builder handoff

Written by the builder lane so a fresh session can pick up without the chat history. Facts
only; nothing here is a review verdict. The note the previous session left is on
`duff/brave-archimedes-tvpjyi` (`c7002f3`); this one replaces it for this branch.

## Godot 4.8 lane, 2026-12-11 (branch `claude/project-thread-crna44`, local until Duff says push)

Read this first if you are on the 4.8 lane. Built from `4cd35cb` as an isolated experiment; the
4.7.2 candidates (`4cd35cb`, `6e7671c`, `7012161`, `b7ddb74`, `0b697c5`, `54f40c4`), their review
branches, PR #5 and the Nexus board are untouched.

- **Engine:** official 4.8-stable (`4.8.stable.official.6b1d9928d`), Linux editor and export
  templates from the godotengine GitHub release, both checked against its SHA512-SUMS.txt.
  `config/features` says 4.8; re-import only added new default keys to the `.import` files.
  The 4.8 upgrade page lists nothing this project uses. Compatibility renderer, unchanged.
- **Art delivered by Duff/Vig on Dec 11 (Drive, sizes match), in `episode/bosses/`, as delivered:**
  `Drift-Five.glb` (five-head Hydra, 109,897 tris, SHA-256 7245474898b6...), `False-Green.glb`
  (from False-Green-private.zip 1,797,967 B, its SHA256SUMS all OK; 25,848 tris),
  `Scope-Creep-70k-768-mobile.glb` (70,000 tris, 5c0826e114d6...), `Fable-35k-768-mobile.glb`
  (35,000 tris, 12f44b30ef57...). Music `audio/theme.mp3` = Fox-Office-After-Hours-v3.mp3
  (802,169 B, bf23a7ec26ec...), cleared by Duff in the task thread, Dec 11 01:32 UTC.
- **What uses them:** the Hydra is the five-head model; the rules' three heads ride on Vig's,
  Claude's and Blitzo's heads (Torque's and Draper's sway). No rule changed. False Green stands
  by the build board (wink clip looped, flinch on a red, slump when both fakes are proven). The
  Scope Creep model rises in front of the cabinet as the tray fills; cards and paper arms stay.
- **Fable rig:** `bosses/fable_rigged.glb`, made by `tools/rig/rig_fable.py` (bpy 5.3.1): arms
  dropped 20 degrees from the A-pose by a temporary arm rig, then distance-based weights (bone heat
  does not solve on this Meshy mesh) onto the cast's bone names with unrotated rests. In game it
  copies Claude's skeleton every frame, so walk, acting and the outage freeze carry over; Claude's
  mesh hides while it shows. Renders of the acting poses: `bosses/renders/`. Not a hand rig: no
  face bones are weighted, feet can slide a little (its legs are longer than the cast's), and its
  realistic proportions stand next to the cast's chibi ones. An art call for Duff/Vig.
- **Splash:** 2.5 s, exact `art/splash_logo.png` (SHA-256 c08ec5ab..., the canonical file) on
  black with the wordmark "3i’d Fox Studios" (the Creative Lock's wordmark), once per launch.
- **Checks:** `tools/episode_checks.sh` (13 touch runs + rules + bad save) and the fox walk/crew
  tests pass on 4.8; `tools/perf_stage.gd` gives visible triangles per set-up (worst 166,786 in
  Scope Creep, of 300,000). Frame times from it are a software renderer, not a phone.
- **Not done here:** an APK (no signing route without making a key, which the rules forbid);
  person-timed play length; phone performance; independent review; the exact rejected Fable v1
  emblem screenshot for the Hydra (the drawn `art/drift_emblem.png` is still used).


## Checkpoint 2026-12-10 21:40 UTC: fix round 1

Read this section first; the 19:00 section below is the build it starts from.

- **Pushed at 20:18 UTC on Duff's yes:** this branch at `6e7671c` (draft PR #5, not merged) and
  `review/slop-wars-episode-6e7671c` @ `3ad421b`, which holds both frozen ZIPs, their sizes and
  SHA-256 (`review-build/README.md` there). Logged on the Nexus board at 20:21 UTC.
- **Vig, board 20:40 UTC:** source and manifest verified; scope check PARTIAL; no independent play
  yet (no rendered access); the three mob models need a reviewer other than Vig.
- **Fix round 1, relayed from Duff at 21:14 UTC, code only:** (1) the coach gives away answers;
  (2) the finale can't be lost and ignores earlier choices; (3) play may come in under 15 minutes.
  Art gaps (five-head Hydra, False Green and Scope Creep stand-ins, unrigged mobs) are out of
  scope for this round.
- **What this round changed** (commits after `6e7671c` on this branch; `README.md` has the detail):
  the coach has three steps (how things stand; after one wrong call a pointer; after two the
  answer), tutorial excepted; the release is eight calls, can slip and be retried, and its spare
  calls, marked answers and lines follow the morning's record; a play clock (whole run, and time
  at the controls) is saved and shown on the SHIPPED card. New touch run `slip`; the default check
  list is thirteen runs.
- **Play length is still not timed by a person.** The release adds eight decisions and the clock
  makes any play measurable; whether a first play lands in 15 to 18 minutes at the controls is
  for a human play to say. Do not report it as met.
- Same rules as before: ask Duff before any push or board post; no merge, release or jam
  submission; `6e7671c`, `7012161`, `b7ddb74`, `0b697c5`, `54f40c4` stay untouched.

## Checkpoint 2026-12-10 19:00 UTC

### Where things are

| What | Where | State |
|---|---|---|
| This lane | `duff/funny-bohr-6bnit9` | five incidents, built on `b7ddb74`. Pushed at `6e7671c` (see above); later commits are local until Duff says push |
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
