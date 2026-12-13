# Blitzo (red fox): desk/stamp pass 1, red fox side only

Private asset branch. Not approved, not for merge, release or game integration. Torque's side (Vig's assets/torque-stamp-study), the game build, the game camera, Claude's branches and blitzo/t057-anim-contest were not touched.

## Source
- Branched from a1ebc561a13986e9e3d559ea0f13bbc7166f7562 (handoff/blitzo-controls).
- Approved master Blitzo-35k-KinemIQ-talking.glb: SHA-256 0c776d022da5f4f5a97c38f5ebd027995565d6f115b4c46a9bfb9cfddfddb802 (left unchanged).
- Rig used: Blitzo-controls-v1.glb rebuilt with handoff/blitzo-controls/restore.py, SHA-256 b44a7fe354f8646e7b9bc1b0f1a3230cb4a884e98c2af6e1c6dd92692ecc7bd8. It is not committed here because restore.py rebuilds it byte for byte.
- Desk dressing: Blitzo's QA desk props from 7a6aa21 project/episode/stage.gd lines 179-183 (ink pad #7a1f2b, stamp body r 0.07 h 0.16 #b23a48, handle r 0.035 h 0.14 #5a3a2a), plus a plain paper sheet.
- Godot 4.8.stable, gl_compatibility, xvfb, opengl3, fixed 30 fps, 720x1280. Blender 4.3.2 (official free tarball) was used only to turn the export into the editable .blend.

## Files
- anim/Blitzo-red-fox-stamp-pass1.blend: editable Blender file with packed textures. The action is blitzo_red_fox_stamp_pass1 at 30 fps, frames 0-175, plus the stamp prop's action.
- anim/Blitzo-red-fox-stamp-pass1.glb: Godot GLTF export of the derived rig, the stamp prop and the baked clip. Godot's exporter also wrote a stray PhysicalBoneSimulator node and an Icosphere helper; both can be ignored.
- anim/blitzo_red_fox_stamp_pass1.res: Godot Animation with track paths relative to the GLB root (Blitzo_ActualRig/Skeleton3D:<bone>, PawCurlRight blend shape, StampProp position).
- anim/per_frame_log.txt: elbow angle, reach, wrist bend, palm-to-knob error, curl, stamp position and elbow X for every frame.
- clip/..._portrait_720x1280_30fps.mp4: the shot at full speed. 176 frames, 5.87 s.
- clip/..._side_check_720x1280_30fps.mp4 and clip/side_check_contact_sheet.png: side-on orthographic check from the fox's right side.
- tools/stamp_pass.gd: the editable study (IK, keys, cameras, bake). Run it from a folder with tools/project.godot and the restored rig saved as blitzo_controls.glb: `godot --path . --resolution 720x1280 --fixed-fps 30 --script res://stamp_pass.gd -- OUT desk|side|top|check|bake`.

## Order of work and why
1. Elbow and wrist first, with no finger work. This used a right-arm two-bone IK with the elbow pole set down and slightly back and in, (0.1, -1, -0.35), so the upper arm hangs and the forearm reaches forward. Across the clip the elbow stays between 1 cm outside and 7 cm inside the shoulder line (shoulder X -0.203; elbow X runs from -0.213 to -0.133), so it doesn't flare. The elbow moves at most 3.5 degrees per frame.
2. The wrist is held at the rig's own rest relation to the forearm, which counts as neutral (the measured hand-bone-to-forearm angle is a constant 12.4 degrees, the same as at rest). The forearm twist is chosen each frame so the palm faces the desk. I tried aiming the paw forward and down instead, but that folded the wrist 41-58 degrees, so I rejected it. That is the AIM_HAND flag in the script.
3. The props had to fit the rig. This rig's arm (upper 0.24 m plus forearm 0.19 m) can't reach a desk at the game's stamp height without straightening or flaring. In this study only, the desk top is set to 0.80 m and the stamp is scaled to 0.75. Both are logged as deviations from stage.gd.
4. Only then the fingers and beats. The palm is solved onto the top of the handle knob, and the wrist is corrected over four iterations so the palm stays within 7.1 mm of the knob across frames 46-140. Beats: hold 0-14; reach 14-46; contact 46; grip (PawCurlRight 0 to 0.85) 46-54; lift 54-70; carry over the paper 70-84; stamp 84-90; press hold 90-98; lift and return 98-124; set-down 124-132; release (curl 0.85 to 0) 132-140; withdraw 140-170; rest to 175.
5. Prop stillness: the stamp sits at exactly the same transform on the pad on every frame before 54 and after 132. Between those frames it follows the grip point, stays upright and doesn't rotate.
6. The shoulder stays relaxed. The clavicles stay at rest on every frame, the chest gets a 5-degree settle forward and the head tips down toward the paper. The left paw hangs relaxed.

## Controls used
upperarm_r, lowerarm_r and hand_r (IK); upperarm_l, lowerarm_l and hand_l (relaxed hang); spine_02 (5-degree lean); Head (look down); the PawCurlRight blend shape. The KinemIQ idle is switched off for this clip.

## Missing controls (logged, model not swapped)
- No finger or thumb bones. PawCurlRight is one light aggregate curl (0.39 rad maximum), so the fingers can't wrap the handle. The grip reads as the palm on top of the knob with the fingers lightly curled, not a wrapped hold.
- No independent thumb. It can't oppose the handle.
- No twist or roll bones in the forearm. The palm-down twist is all on lowerarm_r, so the sleeve cuff can pinch.
- No IK or pole controls in the rig. The IK is solved in the study script and baked to FK keys.

## Known flaws (honest)
- Gloves: the approved master's paws are textured as dark stitched gloves. Duff's direction is bare furry paws, no gloves. This pass doesn't repaint them (art change, not authorized here), so the gloves are still visible. They need a separate approved texture fix.
- The grip is weak for the reason above. Fingers rest on and over the knob rather than wrapping it.
- The palm can creep up to 7 mm against the knob during the hold. It's small at phone size but visible in the side check.
- No ink mark appears on the paper after the stamp. No mark prop was added.
- During the lift the paw pitches up about 15 degrees with the forearm.
- This is a standalone study with the game's lights and colors. The shot is framed along the game's close_up(i) lens direction, pulled in on the desk (Camera3D fov 34). That framing is a reference and not a game-camera change. I found no committed desk/stamp scene with a camera in the repo to match exactly.
- Offline render only. There has been no phone or performance test and no independent review.
