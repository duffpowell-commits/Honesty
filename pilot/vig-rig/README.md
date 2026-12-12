# Vig rig pilot: step, turn, settle (Blitzo, Dec 12 2026) — v2

Isolated motion study on the approved Vig rig only. Nothing in project/ changes. Not integrated into the game, not reviewed independently.

## Fix round 1 (v2, same pilot)

| item | v1 | v2 |
|---|---|---|
| settle-step glide, right paw f108-110 | ~54 mm (low-paw run f108-201: 54.3 mm) | 0.8 mm (f108-201, includes the landing) |
| left-paw pivot hand-off, f32-35 | 19.0 mm | 0.0 mm (left paw f0-33 pinned run, nothing within 30 mm of floor slides) |
| right-paw slip f51-52 | 6.9 mm | 0.3 mm (step f30-51 run) |
| settled-idle drift | 2.5 mm | 0.5 mm (right), 0.1 mm (left) |
| worst planted-paw slide anywhere | 19.0 mm | 1.4 mm (right paw, turn f69-90) |

What changed in tools/bake.gd, and why:
- Contact is now detected per paw from its height (ankle within 30 mm of the floor to plant, above 60 mm to release), and the paw is pinned in x/z with leg IK for as long as it is planted. Why: v1 chose the pivot by comparing paw heights each frame, which flipped on tiny differences and let the planted paw ride along.
- The pivot hands over only when the old pivot has left the floor and the other paw is down. Why: that was the 19 mm hand-off slide.
- The 90° turn is spread over the swing windows only (a sine bump each) and held through double support. Why: rotating the body while both paws are down can't be done without one of them sliding.
- The settle step is now an explicit arc: the trailing paw lifts 5 cm, travels to the idle stance spot beside the leading paw, finishes its horizontal travel at 80% of the step, then lowers straight down onto a pinned spot. Why: v1 blended the walk into the idle, which dragged the paw along the floor.
- The first lift-off frame of the start step rises straight up. Why: it skidded 6 mm.
- Knees, hip raise, arm swing and ear/tail follow-through are unchanged. Settle-phase knee flex is now 8-28° (v1 8-79°), because the settle no longer drags a half-blended leg.

Caveats, measured on the ankle joint only: while a paw is planted, the ankle height still follows the donor's heel roll, so the sole's ball/toe slide isn't measured and the rig has no toe bone to measure it with. The max single-frame paw step is 141 mm (frame 39, mid-swing, about 4 m/s), which is the donor's own swing speed.

## Inputs (verified by SHA-256 on the box)
- Rig: Vig-professional-third-eye-blink.glb, ef4bfc05c13ab63114c4e81b60ab79d4dced66bfcd9cafa6f2770f656137201b (the hash the director blueprint names), from Duff's Drive archive Vig-professional-logo-blink-proof.zip (31545c3d...e41c3). It's private, so it's not committed here. bake.gd expects it at res://assets/vig_rig.glb.
- Donor motion: KinemIQ_Free_Animations_CC0_GLB.zip (CC0, Quaternius UAL motion), 64ca5ab4...bffc. Clips: Walk_forwards, Idle_relaxed.
- Engine: official Godot 4.8.stable.official.6b1d9928d.

## Why the old pipeline fails on this rig (measured)
1. fox_gait.gd / fox_mover.gd expect legacy bones (footL, hips, heel/toe markers) and identity rest bases. This rig has 25 UE-style bones with nonidentity rests (thigh about 174°, foot about 47°).
2. The GLB has only KinemIQ_Idle_talking and ThirdEyeBlink: no walk, turn or locomotion clips.
3. The scene origin is at the pelvis, so it needs a ground offset (+0.904 m).
4. A straight donor copy crouches: the donor idle has 27-32° knee flex.

## Measurements, v2 (30 fps, baked poses)
Foot slide:
- foot_l, planted (pinned by the bake): idle_start f0-33 0.0 mm; step f48-72 0.1 mm; turn f87-201 0.1 mm
- foot_l, independent: every frame with ankle < floor+30 mm: idle_start f0-22 0.0 mm; step f48-60 0.1 mm; turn f87-201 0.1 mm
- foot_r, planted (pinned by the bake): idle_start f0-14 0.0 mm; step f30-51 0.3 mm; turn f69-90 1.4 mm; settle f111-201 0.5 mm
- foot_r, independent: every frame with ankle < floor+30 mm: idle_start f0-15 0.0 mm; step f30-40 0.3 mm; turn f69-79 0.1 mm; settle f108-201 0.8 mm

| phase | frames | knee flex L / R | forearm swing L / R (fwd+) | pelvis side shift vs feet | pelvis bob | ears | tail |
|---|---|---|---|---|---|---|---|
| idle_start | 15 | 8..12° / 8..11° | -18..-13° / -25..-22° | 2 mm | 8 mm | -0..1° | 0..0° |
| step | 39 | 8..82° / 8..90° | -23..10° / -25..9° | 59 mm | 57 mm | -6..7° | -10..2° |
| turn | 39 | 8..82° / 8..82° | -23..10° / -25..9° | 61 mm | 57 mm | -6..7° | -20..2° |
| settle | 19 | 8..28° / 8..25° | -23..-9° / -22..2° | 46 mm | 32 mm | -3..2° | -6..-1° |
| idle | 90 | 10..15° / 8..8° | -19..-13° / -26..-22° | 3 mm | 9 mm | -1..1° | -0..1° |

The original ThirdEyeBlink plays twice in the settled idle (frames 144,145,146,194,195,196).

## Known gaps
- Only the third eye blinks; the rig has no lids for the other two eyes.
- No comedic reaction clip or character-specific idle acting yet.
- Offline renders only (llvmpipe, Godot 4.8 compatibility renderer under xvfb): no fox_mover hookup, no web export, no phone check.
- Blitzo built this, so it needs independent review by Torque or Reynard, and Vig's visual call.

## Reproduce
godot48 --headless --import . ; godot48 --headless -s tools/bake.gd ; xvfb-run godot48 --rendering-driver opengl3 -s tools/render.gd
