# Blitzo • expression and ink study

One private asset study on astra/blitzo-face-study. Parent b8033196a4e0e40742510b76545f11da732ca96f. Verified the parent manifest and opened ../astra-red/Blitzo.blend (SHA-256 cf1e5bdc3c563db081afc2ceb0cf7ad642e4fe6c006b31273e3c3667d9440004) in Blender 4.3.2 before editing. No changes to source branches, master assets or game. Study dimensions remain 0.80 m desk and 0.75 stamp scale. The real 1.08 m desk, device playback and independent review remain untested.

## Watch

Blitzo-face-and-ink.mp4 plays at 30 fps, 432 × 768. First watch frames 0–175 in portrait. The second view starts at 5.87 s and replays frames 60–151 from Blitzo's side. Paper is blank through 89. First contact is frame 90 at 6.87 s in the replay, press through 98, then lift and reveal. The imprint stays on the sheet. Ink.png shows 60, 90 and 132. ThreeQuarter.png is the questioning look at 38. Expressions.png shows baseline, skepticism, baseline at impact, surprise and return (0, 38, 90, 108, 175).

## Face

The main brows and pupils are textured across the sculpted facial surface. There are no separate eyeballs or brow joints. The three closing lids are separate fitted geometry. AlertRest softens the brow and opens the inner eye corners. WryCorner lifts one corner. LookLeft and LookRight shift the existing textured eye region a little before QuestionBrow and Caught. These are local surface morphs, limited by the underlying triangles. The matching lid morphs follow the same face triangles. RestBlinkFit follows the main blink at this baseline. A slight seam at the lower lid is still visible in close inspection. No extra head movement or painted expression.

A fully closed smirk remains blocked. The original open muzzle exposes a protruding tongue and teeth. Its single JawOpen control only opens farther. No independent lip seal, tongue retraction or tooth controls exist. The mouth remains open to preserve those surfaces. See Controls.png for the zeroed original face, left lid, right lid, third lid and jaw individually exercised in Godot. Zero all new face and lid keys for the original expression. Retain the original hand keys.

## Ink and reproducibility

The owner standard at dcd64adf8a97f8deac3aeed6c0d88294d6cb7863 specifies PASSED for Blitzo. The parent stamp has a plain ten-sided underside. The procedural dark burgundy mark follows that footprint, with the letters upright toward the actor. The Godot paper shader receives the stamp center in sheet coordinates at first contact, with no overlay geometry. The paper and ink are part of the standalone Godot study. Face.blend and Face.glb contain the actor and stamp. Use the included Godot files together for the complete proof.

From this folder, with a display and Godot 4.8.stable.official.6b1d9928d, run the following commands. The ink view uses the same timeline. Use check for the angle and close stills.

    godot --audio-driver Dummy --resolution 432x768 --fixed-fps 30 --script portrait.gd -- /tmp/face portrait
    godot --audio-driver Dummy --resolution 432x768 --fixed-fps 30 --script portrait.gd -- /tmp/die ink
    godot --audio-driver Dummy --resolution 432x768 --fixed-fps 30 --script controls.gd -- /tmp/controls check
    blender -b ../astra-red/Blitzo.blend --python-exit-code 1 -P verify.py

The fixed-step Godot AnimationPlayer capture uses software OpenGL. verification.txt compares the reopened files. Original texture bytes, original shape coordinates, rig and prop matrices and paw and jaw values match. No affected face triangle reversed its normal against the source at sampled frames. This does not certify every possible morph combination. expression.py and make_ink.py are optional regeneration scripts that overwrite their respective outputs.
