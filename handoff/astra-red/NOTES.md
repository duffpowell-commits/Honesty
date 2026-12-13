# Blitzo • red fox stamp motion proof

Private study on astra/red-fox-stamp-derivative. One derivative writer. Source and parent are 1da5ec3e070252b28821dfc0f1d17345aae02ef5. Verified and opened ../blitzo-red-fox-stamp/anim/Blitzo-red-fox-stamp-pass1.blend in Blender 4.3.2 with three packed textures before editing. Its SHA-256 is 3ed951e79a04d4bdd99f123a7c7c02215cf684f523232f8137d8975c40d12dd5. See the parent's NOTES.md and owner standard at dcd64adf8a97f8deac3aeed6c0d88294d6cb7863.

**Fit is unproven.** The game desk is 1.08 m. This proof retains the 0.80 m study desk and 0.75-scale pink/red stamp. No shared scene edits, game integration, ink lettering, device test, independent approval or release. The paper stays blank.

## Playback

Blitzo.mp4 runs portrait first and right side from 5.87 s. Each view plays frames 0–175 at 30 fps. overhead.jpg shows 46, 54, 70, 90, 132 from left to right. Blitzo.glb includes the animated character and prop. capture.gd adds the inherited study set and lights. Godot 4.8.stable.official.6b1d9928d loads the GLB directly via GLTFDocument. The AnimationPlayer advances 1/30 s per output frame in software OpenGL. This fixed-step capture measures motion at authored speed. It does not measure hardware performance.

Run from this directory with a display and Godot 4.8. Use side or check in place of desk for the other views.

    godot --audio-driver Dummy --resolution 432x768 --fixed-fps 30 --script capture.gd -- /tmp/blitzo desk
    blender -b Blitzo.blend -P audit.py

## Edit and review

Open Blitzo.blend. The inherited head, chest, left arm and rest joints remain. The relaxed left paw hangs beside the desk. The right arm reaches from a brief anticipation, closes from 46 to 54, lifts, strikes and holds 90–98, seats at 132, opens through 140 and settles at 170. The grip drives a small rigid prop tilt in flight. The original muted tracks are retained. Keep them muted. The active arm, stamp and shape actions play together. derive.py records the edits from the pinned source. Running it overwrites the derivative outputs.

The focused adjustment reduced wrist bend and constrained the existing finger surfaces around the octagonal handle. R_Open, R_Oppose and four digit morphs are pose controls on a continuous mesh, with shared boundaries. They are designed to close together. Extreme independent posing remains untested. Both hands use a reversible dark matte color draft. Reassign material slot 1 to Material_0 to recover the original texture. No packed image was painted. The wrist transition, angular finger silhouettes and bare fur appearance need art review. Stitched gloves remain unacceptable.

The reopened Blender file shows at most 11.70° between hand and forearm under load, 17.47° overall. The elbow stays within 8 mm outside the shoulder line. The planted stamp transform is constant across both rests. Relative hand translation spans under 0.001 mm during 54–132. Paw faces against the stamp body and handle gave no triangle overlaps on integer frames. At 54 the closest sampled triangle point is about 0.039 mm outside a handle flat. The closest individual vertex is farther away. These measurements do not certify subframes or all costume contacts. See measurements.txt and playback.txt.
