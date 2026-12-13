# T-057: Vig on his approved rig in the office (builder checkpoint)

Builder: Claude, Nexus lease 3c9a9ee1 on T-057. Base 48b52a12fdba781ed7e22d7acb9071ea45dd8cb1. Private branch
`claude/project-thread-4duqrd`. Builder evidence only: not a review, not acceptance.

## Inputs (verified before any edit)
- Blitzo's handoff `Slop-Wars-Vig-Motion-v2-Handoff.zip` from branch `assets/vig-motion-v2-handoff` (a7e4a4d):
  21,269,896 bytes, SHA-256 0a10df3ceae36cf90c3b33e4d199d684ce2c4a094475968793a8871ed42c6cec, all 17 SHA256SUMS OK.
- Copied unchanged into `project/cast/vig_rig/`: `vig_rig.glb` (ef4bfc05c13ab63114c4e81b60ab79d4dced66bfcd9cafa6f2770f656137201b)
  and `vig_pilot_anims.res` (edf56f42acc62c5738ece5b85be73589e0f1e78d97268767f3f5d95d56f5ffb1). Not re-baked, re-rigged or
  re-exported; the `vig_rig_*` images beside them are Godot's import of the GLB's own embedded textures.
- Engine: official Godot 4.8.stable.official.6b1d9928d, Web templates 4.8.stable (both SHA-512 checked against the release list).

## What changed (Vig only)
- `fox_walk/vig_mover.gd`: Vig's own mover, same calls as the cast mover. One movement owner at a time:
  in play the mover travels and the rig plays `walk_inplace` / `idle_inplace` with the rig node held at +0.903926 m;
  in the cinematic the mover stands still and `step_turn_settle` moves the rig node itself; at the end (or on Skip, or any
  new cue) the clip's end becomes the mover's place and heading and the in-place idle takes over.
- `episode/stage.gd`: Vig is built from the approved rig with his own materials and logo (no cast paint, no shoulder patch).
  New mark `arrive_vig` (-1.1, 0, 0.9), facing 0.3 rad. `vig_settle_in(mark)` starts the clip where it must start to end
  on the mark. Shadow and name tag follow his body.
- `episode/episode.gd`: the opening plays Vig's arrival (step, 90 degree turn, settle) at game speed; the title screen
  stands him at the clip's start. His old "write" gesture in the first seconds is dropped (he is walking then).
  No dialogue, tutorial or Large-text code changed.
- `episode/acting.gd`: the acting layer stays on for Vig. Pose names map to his bones by side, turns are taken in each
  bone's rest frame, and it never touches the pelvis, the rig node or his legs. The other three foxes are unchanged.
- `fox_walk/fox_crew.gd`: `add_fox` takes an optional mover script.

## Builder checks (run on this source)
- `tests/vig_rig_tests.gd`: VIG RIG PASS (28 checks). Seen red: walking the clip onto `desk_vig` fails the desk-clearance check;
  `deterministic = true` fails the legs-untouched check; the first hand-over bug failed the floor-offset check.
- `tests/fox_walk_tests.gd` FOX WALK PASS, `tests/fox_crew_tests.gd` FOX CREW PASS, `tools/episode_checks.sh` EPISODE CHECKS PASS
  (rules, bad save, 13 touch runs).
- Clips (game speed, 30 fps, real episode from the title's New game, software renderer):
  `vig_office_game_camera_844x390.mp4` (the game's own camera) and `vig_office_fixed_view_1280x592.mp4` (still camera on his path).

## Open: the third-eye blink is not visible in game
The blink fires in game (ThirdEyeClosed reaches 1.0 at 4.70-4.97 s of the clip, and every few seconds in play), but the lid
does not cover the eye: `third_eye_in_game_open_vs_closed_value.png`. Cause, measured: the lid mesh is weighted 100% to
`Head`, while the face around the third eye is weighted to `Head`, `neck_01` and `spine_03`. The pilot clips hold the head
about 13 degrees from the rig's own pose, so the face moves off the lid. At the rig's own pose the blink shows (isolated render).
A scratch test (not committed) that gives the lid the same bone weights as the face under it makes the blink close the eye in
the pilot idle pose: `third_eye_lid_weight_scratch_test.png`. That is a skinning change to the lid, so it waits on Duff.

## Not done
No Web ZIP yet (waits on the blink decision), no merge, no itch upload, no other fox, no WRR change, no phone check,
no independent review.
