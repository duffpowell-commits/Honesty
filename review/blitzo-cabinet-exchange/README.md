# Cabinet exchange, pass 1 (Blitzo): Claude dodges the coffee machine

One exchange only, for Duff and Vig to judge before any more is animated. It's built on Honesty PR #12's source commit
`7a6aa21ceb9dcdf9665beffa758c69a9f41fb169` ("T-057: four foxes on their approved rigs in the opening"). The PR head was
`6a1de2921b8dd4f88d363f62c3a0e1ae8e394dbf` (the Web runtime commit on top of it) when I checked. Only files under this folder were added.
No game code, camera code, GLB, rig, material, Claude branch or PR #11/#12 branch was touched. The contest branch
`blitzo/t057-anim-contest` is untouched.

## The exchange (lines exactly as in the build, `episode.gd` `opening()`)
1. Beat: the cabinet rattles and prints, and the camera moves to `cabinet` in 0.9 s. Then there's a 0.9 s pause.
2. "Vig: Claude, tell me that noise came from the coffee machine."
3. "Claude: I would love to tell you that."
The lines are unchanged from acd24326. Lines advance on the player's tap, so the read pace is the capture's choice:
| Event | Clip time | Time from New game |
|---|---|---|
| Cabinet beat starts (tap past Claude's printer-driver line), clip frame 0 | 0.00 s | 11.93 s |
| Vig's line on screen | 0.97 s | 12.90 s |
| Claude's line on screen (tap at 4.6 s) | 4.63 s | 16.57 s |
| Clip ends, Claude's line still up (Torque's next line not shown) | 10.00 s | 21.93 s |
Earlier taps: Vig's first line 4.0 s after it showed, Blitzo's 3.0 s, Claude's printer-driver line 4.0 s.

## Clip
`clip/t057_cabinet_claude_coffee_dodge_portrait_720x1280_30fps.mp4`: **captured in Godot 4.8** (4.8.stable.official.6b1d9928d,
the real episode from the title's New game, xvfb + opengl3, `--fixed-fps 30`, every frame saved). Full speed, 10.0 s, 300 frames,
720x1280 portrait (the project's 540x960 layout, scaled up), the game's own `cabinet` camera. Subtitle strip, "Tap dialogue to continue",
Menu and Skip are as built. No audio, no voiceover. SHA-256 64b2208eb06d453a8a4ad6bd9fd485ed88d1f1a56eb80d29ffa59a6fc8685b19, 1,311,912 bytes.
`clip/claude_head_crops_...png`: Claude's head and shoulders cropped from frames 20, 45, 85, 120, 165, 178, 220 and 285 of the clip.

## The acting
- **Hears his name (1.0 s):** head snaps to Vig, off screen left. His talking idle drops to a near-hold (82% held) and his paws come
  in to his sides. He's caught.
- **The silence lands (1.4-4.6 s):** his ears flatten back slowly. **The one evasive tell (2.45-3.25 s):** his eyes and head slide to the
  printer, the thing making the noise, then back to Vig with his chin down and a small tilt. He holds that, and takes a breath before speaking.
- **"I would love to tell you that." (4.63 s on):** the idle opens to 35% held, so his paws half open, the gesture he talks with. His chin lifts on
  "love" (a touch too sincere) and his ears half come up. Then his chin drops and his eyes go off Vig to his desk on "that." That's the head
  and eye avoidance.
- **Settle (6.3-10 s):** ears mostly back, paws in again. One quick check back at Vig (8.6 s) and away (9.2 s). No constant bob: the build's
  1.6 degree talk nod is replaced by keyed accents.
- **No jaw motion:** Claude's approved rig has no jaw or mouth control (see below), so the "restrained jaw" is not possible.

## Framing: the portrait picture hides the acting
In the build's `cabinet` shot, portrait Claude is about 1/4 of the picture height and his head is about 30 px wide on a 360 px wide
phone picture. The head turns read, the ears barely do. `framing/claude_cabinet_framing_reference_720x1280.png` is ONE reference
frame from my capture script only (`tools/capture_cabinet_exchange.gd ... ref`), at 2.4 s, the tell. The camera keeps the `cabinet`
shot's viewing direction and a 34 degree FOV, pulled in to 2.1 m from a point 1.45 m above Claude's spot (look at Claude + (0.05, 1.45, 0)).
His head and shoulders fill the picture, with the printer still at the edge for the glance. This is for Claude (the builder) to judge and
implement. I did not edit his camera code.

## Editable motion
- `anim/cabinet_claude_dodge_performance.gd`: the source. It's a cue sheet: `LOOKS` (look targets on the game's Acting API), `HOLD`
  (how much of the talking idle is held), `KEYS` (head, chest and arm offsets), `EARS`. Times are seconds from T0.
- `anim/t057_cabinet_claude_coffee_dodge.res`: the baked Godot 4.8 `Animation` (30 fps, 9.93 s, 28 tracks: all 25 bones, pelvis
  position, and the rig node's position and rotation). It's Claude's final pose (build idle, acting and this layer). Root is in place: Claude
  doesn't move, and the root tracks hold his spot. Track paths are relative to the rig node (`Claude-35k-KinemIQ-talking`, the `fox` child of
  his mover): `Claude_ActualRig/Skeleton3D:<bone>`.
- `tools/capture_cabinet_exchange.gd`: the harness.

## Rig versions (as in 7a6aa21, unchanged)
- Claude: `project/cast/rigs/Claude-35k-KinemIQ-talking.glb`, 14,010,512 B, SHA-256 d6c9e506bf0c1978c3e7c92d8cd5fa0e7ccf969ca1dbe1950d344d34d113a08e (approved, `assets/fox-rigs-approved` @ edde8714)
- Torque: `project/cast/rigs/Torque-35k-KinemIQ-talking.glb`, c18d92b13ca65fff8d7729afeba64892538c5912ebccc3d663dbab0b7bbe7564 (not in frame)
- Blitzo: `project/cast/rigs/Blitzo-35k-KinemIQ-talking.glb`, 0c776d022da5f4f5a97c38f5ebd027995565d6f115b4c46a9bfb9cfddfddb802 (not in frame)
- Vig: `project/cast/vig_rig/vig_rig_lidfix.glb`, 8f393f819fee21729941dc5e1f85015893197bfde819f3bd2d49cc9f91f9e0dd (off screen; not animated in this pass)

## Missing controls on Claude's approved rig (logged, nothing swapped)
25 bones: pelvis, spine_01-03, neck_01, Head, ear_l/r, clavicles, arms, hands, legs, tail_01-03. One mesh with **no blend shapes at all**.
His only clip is `KinemIQ_Idle_talking_relative` (2.97 s), which drives the body, head and tail_01 but not the ears, spine_01 or tail_02/03.
- No jaw bone or mouth shapes, so no jaw or lip motion on his line.
- No eye bones and no eyelid shapes, so no blink and no eye aim. Head and neck aim carry his eye-line. The face texture can't change.
- No brow bones or shapes (acting.gd moods are no-ops on him).
- No finger bones (`hand_l`/`hand_r` only). The approved rig's hands render dark, like gloves. That's the delivered model, not changed here.

## Re-render
1. Check out this branch. In `project/`: `godot --headless --path . --import`, then `ln -s ../review/blitzo-cabinet-exchange _blitzo_cab`
   (a local link, never commit it).
2. `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 720x1280 --fixed-fps 30 --script res://_blitzo_cab/tools/capture_cabinet_exchange.gd -- /tmp/frames res://_blitzo_cab/anim`
3. `ffmpeg -framerate 30 -i /tmp/frames/%05d.png -c:v libx264 -pix_fmt yuv420p -crf 18 out.mp4`
4. Framing reference: the same command with `-- /tmp/ref "" ref`.
