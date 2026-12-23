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
- `tests/vig_rig_tests.gd`: VIG RIG PASS (31 checks, including both GLB hashes and the game using the derived copy).
- `tests/vig_blink_render.gd` (xvfb, rendered): VIG BLINK PASS. Third eye open 6624 white px, shut 453, open 6636 in the
  arrival; 6733 / 493 / 6562 in play idle. Seen red on the approved original: shut 6778 and 6665.
- Also seen red: walking the clip onto `desk_vig` fails the desk-clearance check;
  `deterministic = true` fails the legs-untouched check; the first hand-over bug failed the floor-offset check.
- `tests/fox_walk_tests.gd` FOX WALK PASS, `tests/fox_crew_tests.gd` FOX CREW PASS, `tools/episode_checks.sh` EPISODE CHECKS PASS
  (rules, bad save, 13 touch runs).
- Clips (game speed, 30 fps, real episode from the title's New game, software renderer):
  `vig_office_game_camera_844x390.mp4` (the game's own camera) and `vig_office_fixed_view_1280x592.mp4` (still camera on his path).

## Third-eye lid: derived GLB copy (Duff, Dec 13, 00:40 CST: "Derived GLB copy")
- Before: the blink fired (ThirdEyeClosed 1.0) but the lid closed below the eye in game: `third_eye_before_fix_original_rig.png`.
  The lid was weighted 100% to `Head`; the face under it to `Head`, `neck_01` and `spine_03`, and Blitzo's clips hold the head
  about 13 degrees off the rig's own pose.
- `project/cast/vig_rig/vig_rig_lidfix.glb`, made by `project/tools/rig/vig_lid_weights.py` from the approved GLB:
  13,961,456 bytes (same as the approved file), SHA-256 8f393f819fee21729941dc5e1f85015893197bfde819f3bd2d49cc9f91f9e0dd.
  Only the lid's JOINTS_0 and WEIGHTS_0 bytes differ (the script refuses any other change): each lid vertex takes the blended
  weights of the six face vertices nearest where it rests when the eye is shut. Lid now Head 69%, neck_01 22%, spine_03 6%,
  spine_02 2%. Same JSON, positions, normals, UVs, blend shapes, materials and textures; the four textures Godot extracts from
  the two files are byte-identical.
- Approved original kept byte for byte beside it: `vig_rig.glb` ef4bfc05c13ab63114c4e81b60ab79d4dced66bfcd9cafa6f2770f656137201b.
  The game uses the derived copy; the original is left out of the Web export (`export_presets.cfg` exclude filter).
- Seen: `third_eye_blink_open_closed_open.png` (top row after he settles in the arrival, bottom row the play idle blink) and
  `third_eye_blink_in_fixed_clip_frames_138-152.png` (the fixed-view clip at game speed: open, half, closed, half, open).
  A thin white line stays at the lower edge when shut (about 7% of the open eye's white in the rendered check).

## Not done
No merge, no itch upload, no other fox, no WRR or office change, no phone check, no independent review.
