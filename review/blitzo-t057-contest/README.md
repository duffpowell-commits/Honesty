# Blitzo's T-057 animation-contest entry (Slop Wars opening)

Animation-only study for Vig. Built on the frozen T-057 reference `acd24326e85ffd0f14a34b50505a78f687699b4e` (PR #11's source).
Nothing outside this folder was changed: no game code, no GLB, no rig, no material, no build, no Claude branch.

## Contents
- `SHOT_LOG.md`: the opening, entrance to the patty incident's first tutorial prompt, with the gaps and priorities.
- `clip/t057_desk_row_test_shot_portrait_720x1280_30fps.mp4`: the test shot. **Captured in Godot 4.8**
  (4.8.stable.official.6b1d9928d, real episode from the title's New game, xvfb + opengl3, `--fixed-fps 30`, every frame saved),
  full speed, 10.5 s, 315 frames, 720x1280 portrait. It's the game's own camera and layout: the 3D picture fills the top
  of the phone screen, the subtitle strip ("Tap dialogue to continue") is below it, and Menu and Skip are top right. No audio track.
- `clip/third_eye_slow_blink_frames_252_264_280.png`: Vig's third eye open, shut and open in the clip (8.4 s, 8.8 s, 9.3 s).
- `anim/t057_desk_row_performance.gd`: **the editable animation source**, a cue sheet on the game's own Acting API plus keyed bone
  offsets, restrained jaw syllables, blinks and Vig's third-eye blink. Edit times or degrees here and re-run the capture.
- `anim/*.res`: the same performance baked per fox as Godot 4.8 `Animation` resources (30 fps, final pose of every bone that moves
  plus the rig node's position and rotation, eye scales, and Vig's `ThirdEyeClosed` blend shape).
- `tools/capture_t057_test_shot.gd`: the harness that plays the real episode with the performance on top, saves the frames and bakes.
- `SHA256SUMS`.

## Which shot and why
The opening never calls `close_up()`. Its first office dialogue in a held framing with a speaker and a listener is `desk_row`
(`episode.gd` 891-896), so the test shot is New game -> 10.5 s: Vig arrives and says "Quiet morning. Nobody touch anything."
(text on screen at 0.87 s, the build's own 0.8 s pause), then "Blitzo: No bugs since nine. I feel unwell." from 6.0 s, and the
camera lands on `desk_row` at 7.0 s. The camera, lines, line order and Vig's arrival clip are the build's. The one choice I made is
when to tap past Vig's line (6.0 s); in the game the player decides that.

Finding (P0 in the log): in the portrait layout the `desk_row` frame crops Blitzo, who speaks the second line, to the left edge.
His acting (stamp frozen on "Nobody touch anything", then paw to chest on "unwell") reads from 3.3 to 5.5 s, while the camera
still holds him, but not during his own line. I did not move the camera: framing is the builder's and Vig's call.

## The performance (what to judge)
- **Vig, speaking (no mouth on this rig):** surveys the room while he lands (head and eye-line to Torque, then Claude), takes a
  breath and lifts his chin on "Quiet morning.", then lowers his right paw palm-down with a small head dip on "touch". After that
  he turns to Blitzo. His **one readable reaction** comes on "I feel unwell.": one slow third-eye blink (8.55-9.1 s, the rig's own
  `ThirdEyeClosed` shape), a 6 degree head tilt and his ears going flat. Then he settles. The arrival clip's own blinks are untouched.
- **Blitzo:** the stamp hangs in the air on "Nobody touch anything", his ears go back, and the stamp comes down slowly without
  stamping. Before his line he takes a beat looking down at the stamp. His jaw opens restrained, once per syllable (4-7.5 degrees,
  shut at the full stop after "nine"), replacing the build's constant 19 rad/s flap. His habit head bob is damped to 25%.
- **Torque, silent:** thinking, then looks up at Vig on the line and drops his paw. He turns to Blitzo on "nine" and gives a small
  tilt on "unwell".
- **Claude, silent:** types until "touch", then lifts both paws off the keys and holds them (setting up his printer-driver
  confession). He goes back to typing after he looks over at Blitzo.
- Blinks: Blitzo, Torque and Claude blink three times each at different moments, never all at once.

## How to open and re-run
1. Check out this branch. In `project/`, link the folder in: `ln -s ../review/blitzo-t057-contest _blitzo_t057` (the scripts use
   `res://_blitzo_t057/...`; this link is local and must not be committed).
2. `godot --headless --path . --import`, then
   `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 720x1280 --fixed-fps 30 --script res://_blitzo_t057/tools/capture_t057_test_shot.gd -- /tmp/frames res://_blitzo_t057/anim`
3. `ffmpeg -framerate 30 -i /tmp/frames/%05d.png -c:v libx264 -pix_fmt yuv420p -crf 18 out.mp4`
4. To use a baked clip: put it in an `AnimationLibrary` on an AnimationPlayer whose root node is the fox's rig node (the
   `fox` child of its mover). Track paths: `Vig_Professional_Rig/Skeleton3D:<bone>` for Vig, `Blitzo/Skeleton3D:<bone>` (and Torque,
   Claude) for the cast, `.` for the rig node itself.

## Clip names, root vs in place
| Clip | Fox | Root |
|---|---|---|
| `t057_desk_row_vig_quiet_morning` | Vig | **root-moving 0-6.9 s** (it carries the build's `step_turn_settle` rig-node travel onto `arrive_vig`), in place after |
| `t057_desk_row_blitzo_no_bugs` | Blitzo | in place |
| `t057_desk_row_torque_listen` | Torque | in place |
| `t057_desk_row_claude_hands_off` | Claude | in place |
All four are 10.5 s, 30 fps. The bakes are the final pose (build walk, idle and acting plus my layer), not the layer alone. The
layer alone is `t057_desk_row_performance.gd`.

## Rig versions (unchanged, as in acd24326)
- Vig: `project/cast/vig_rig/vig_rig_lidfix.glb`, SHA-256 8f393f819fee21729941dc5e1f85015893197bfde819f3bd2d49cc9f91f9e0dd (derived
  from approved `vig_rig.glb` ef4bfc05..., only the third-eye lid weights changed). Its arrival and idle are the build's `vig_pilot_anims.res`.
- Blitzo `project/cast/blitzo.glb` 15cc2b2c11971616aa530dfd1a3a85d02a215b4b8bf6e8c2866e198ed33a643b
- Torque `project/cast/torque.glb` 5c7de2ebd417729dc7f1911f362a2343f98708ca776e0a1d51ad219b00ee6dd6
- Claude `project/cast/claude.glb` e729912087564192ebdedb111b97a3f2f6eba9350e1efa4d545653f5776761f2
The logo, textures, third-eye blink, subtitles, Skip and the tutorial prompt are as in the build.

## Missing rig controls (logged, not worked around by swapping models)
- **Vig (vig_rig_lidfix.glb, 25 bones):** no jaw bone and no mouth blend shapes, so there is no mouth motion on his lines. No eye
  bones and no main-eye lid shapes, so no main-eye blink and no eye aim; head and neck aim stand in for eye focus. No brow bones or
  shapes (acting.gd's moods are no-ops on him). No finger bones (`hand_l`/`hand_r` only), so no digit acting. Present and used:
  `ear_l/ear_r`, `Head`, `neck_01`, spines, arms, tail, and the `ThirdEyeHalfClosed`/`ThirdEyeClosed` shapes.
- **Cast (blitzo/torque/claude.glb, 25 bones):** no eyelid shapes. The blink here scales the `eye0`-`eye2` bones to 12% height,
  a stand-in that a lid control should replace. No finger bones (one-piece `pawL/pawR`). No eye-aim test was done (eye bones exist).

## Not done
No game code change, no hookup (a builder would call `perform()` from `opening()` or play the bakes), no landscape-layout
capture, no audio, no PR, no merge, no publish, no spending.
