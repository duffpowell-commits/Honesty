# Vig rig pilot: step, turn, settle (Blitzo, Dec 12 2026)

Isolated motion study on the approved Vig rig only. Nothing in project/ changes. Not integrated into the game, not reviewed independently.

## Inputs (verified by SHA-256 on the box)
- Rig: Vig-professional-third-eye-blink.glb, ef4bfc05c13ab63114c4e81b60ab79d4dced66bfcd9cafa6f2770f656137201b (the hash the director blueprint names). It came from Duff's Drive archive Vig-professional-logo-blink-proof.zip, 31545c3d...e41c3 (37,543,143 bytes). It's private, so it's not committed here. bake.gd expects it at res://assets/vig_rig.glb.
- Donor motion: KinemIQ_Free_Animations_CC0_GLB.zip (CC0, Quaternius UAL motion), 64ca5ab4...bffc, from Duff's Drive. Clips: Walk_forwards, Idle_relaxed. These are owner-listed donors, and no new purchase was made.
- Engine: official Godot 4.8.stable.official.6b1d9928d. The zip's SHA-512 matches the official SHA512-SUMS.

## Why the old pipeline fails on this rig (measured)
1. fox_gait.gd / fox_mover.gd expect legacy bones (footL, hips, heel/toe markers) and identity rest bases. This rig uses UE-style names (pelvis, thigh_l, calf_l, foot_l, ...; 25 bones) with nonidentity rests. For example, thigh rest is about 174° and foot rest is about 47°, so procedural angles applied in local space bend the wrong way.
2. The GLB contains only KinemIQ_Idle_talking and ThirdEyeBlink. It has no walk, turn or idle-locomotion clips, so the mover has nothing to play.
3. The scene origin is at the pelvis, not the floor. The mesh spans y -0.95..0.95, so the rig needs a ground offset (here +0.904 m).
4. Also, a straight per-bone copy of the donor gives crouched knees, because the donor's own idle already has 27-32° knee flex. That's the posture Duff rejected.

## What bake.gd does
- Rest-space retarget: target_global = D * C * target_rest, with D = donor_pose * donor_rest^-1 (world) and C aligning each target bone to the donor's rest direction. Why: it keeps the rig's real rest poses instead of assuming identity.
- Hip raise of 2.5 cm, with two-bone IK re-solving both legs to the donor's own foot positions. Why: it straightens the stance knees without moving the feet.
- Contact-anchored root motion. The planted paw is the pivot for translation and yaw, so the step and the 90° left turn don't slide the planted paw. The free paw is IK-locked while it's in contact, and it gets an arc lift during the blended start and settle steps so it doesn't skim the floor.
- Ears lag the head bob, and the tail follows pelvis sway and turn rate. The original ThirdEyeBlink lid shapes play twice during the settled idle (frames 144,145,146,194,195,196).
- Output: vig_pilot_anims.res, an AnimationLibrary with step_turn_settle (6.7 s, root motion on Vig_Professional_Rig), walk_inplace and idle_inplace loops. It uses the rig's own track paths.

## Measurements (30 fps, from the baked poses)
Foot slide:
- foot_l, planted (anchor or IK-locked): idle_start f0-28 0.0 mm; step f32-35 19.0 mm; step f48-67 0.0 mm; turn f87-201 0.0 mm
- foot_l, any frame within 30 mm of floor: idle_start f0-22 0.0 mm; step f48-60 0.0 mm; turn f87-201 0.0 mm
- foot_r, planted (anchor or IK-locked): idle_start f0-16 0.0 mm; step f29-47 0.0 mm; step f51-52 6.9 mm; turn f68-86 0.0 mm; settle f111-201 2.5 mm
- foot_r, any frame within 30 mm of floor: idle_start f0-16 0.0 mm; step f29-47 0.0 mm; turn f68-86 0.0 mm; settle f108-201 54.3 mm

| phase | frames | knee flex L / R | forearm swing L / R (fwd+) | pelvis side shift vs feet | pelvis bob | ears | tail |
|---|---|---|---|---|---|---|---|
| idle_start | 15 | 8..12° / 8..19° | -18..-13° / -25..-22° | 2 mm | 8 mm | -0..1° | 0..0° |
| step | 39 | 8..82° / 8..90° | -23..10° / -25..9° | 61 mm | 57 mm | -6..7° | -10..2° |
| turn | 39 | 8..82° / 8..82° | -23..10° / -25..9° | 61 mm | 57 mm | -6..7° | -20..-1° |
| settle | 19 | 8..31° / 8..79° | -23..-9° / -22..2° | 42 mm | 32 mm | -3..2° | -6..-1° |
| idle | 90 | 8..14° / 8..9° | -19..-13° / -26..-22° | 3 mm | 9 mm | -1..1° | -0..1° |

Knee flex now runs 8-14° standing and 8-90° walking (the swing peak is the donor's). Before the hip raise, the bake measured 27-32° standing.

## Known gaps
- Only the third eye blinks. The rig has no lids for the other two eyes, so the synced three-eye blink isn't possible without new modeling.
- There's no comedic reaction clip and no character-specific idle acting yet. Idle is the CC0 relaxed idle with follow-through.
- At about frames 108-110 the settle step lands with roughly 5 cm of travel in its last three frames while within 30 mm of the floor. The start step's foot_l has a 19 mm shift (f32-35) during the anchor hand-off.
- These are offline renders: llvmpipe, Godot 4.8 compatibility renderer, with xvfb. There's no in-game hookup to fox_mover, no web export, and no phone check.
- I built this, so it needs independent review by Torque or Reynard, and Vig's visual call.

## Reproduce
godot48 --headless --import . ; godot48 --headless -s tools/bake.gd ; xvfb-run godot48 --rendering-driver opengl3 -s tools/render.gd
