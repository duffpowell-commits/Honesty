# Torque • stamp grip study

**Technical review only.** The approved source has dark stitched panels that look like gloves. They remain visible and fail the bare-fur art requirement. This study changes no source art or original bone weights.

[Watch one press at 30 fps](stamp.mp4) · [Editable Blender asset](Torque-paw.blend) · [Tested GLB](scene/torque.glb) · [Godot study](scene/study.gd) · [Checksums](SHA256SUMS)

![Overhead and side at contact, fixed orientation, aligned arm, then grip enabled](press.jpg)

The same cameras show three conditions from top to bottom. The first holds the hand at a fixed orientation. The second changes only the reach. The third adds the grip. The first two are static alignment tests. The actual pickup only runs in the third. The [comparison files](evidence) show reach, approach, press and release at frames 0, 18, 66 and 114.

## Scope and interpretation

I used Torque’s unringed character-left paw as the working side. The supplied image references returned captions and file pointers without viewable pixels, so the side, camera match and original cause in the phone scene are unconfirmed. No blue-pad scene or prior staff Torque stamp performance was available in the inspected handoffs. The octagonal handle and ten-sided red stamp reuse the dimensions and colors from 7a6aa21 project/episode/stage.gd lines 179–183. The blue pad and nearby tabletop are study props. The actor uses the existing torso pose. No chair, second actor, gameplay or shared-camera changes.

## What changed

- The forearm follows the nearby handle with a consistent elbow pole, slight distributed twist and no clavicle translation. In the fixed-hand diagnostic the wrist bent 44.86° at contact. The aligned pose measured 2.45°, peaking at 11.77° across the entire motion. Same mesh, binds, weights and bones. This demonstrated a pose correction before finger work. The elbow moved at most 2.43° per frame and its bend plane never reversed. Some small sleeve-edge and cuff seams remain visible.
- The thumb opens and opposes separately. The index has its own fold. The remaining digits move together. A seam-aware connectivity test at 1 mm below local Y −115 mm found two distal groups of 44 and 118 vertices. There is no safe basis here for claiming three more isolated fingers. For a future hand-only alternative, duplicate the wrist-down mesh, keep the cuff boundary and UVs fixed, separate the joined valleys, add bend loops, transfer weights and compare neutral and grip silhouettes before any swap. Bare fur needs its own art pass.
- The wrist socket captures at frame 30 after seating at 29. The stamp rests through 31, presses on 63–69 and rests again from 100. One owner drives the handle while held. Across 133 frames there was no socket residual over 0.2 mm. A 12-division triangle grid against the octagonal handle estimated 0.29–0.53 mm finger gaps during the hold, and at least 21 mm palm clearance. These estimates use source-space skinning and the planned transforms. They do not guarantee continuous collision clearance or exact GPU deformation. Key views showed no obvious penetration, floating, sliding or elbow snap.

## Reproduce

Godot 4.8.stable.official.6b1d9928d. Run from the checkout with a writable empty output directory. Automatic tangent generation is disabled in the supplied import setting because the prior facial fold has no UVs. The first default import logged tangent errors. The corrected import and original control replay are in evidence.

    godot --headless --editor --path scene --import
    godot --path scene --resolution 640x560 --script res://study.gd -- /absolute/output side

Replace side with top, front or sample. Front renders at 390 × 694. The [clip](stamp.mp4) combines the three synchronized views at playback speed. This was offline rendering without a device performance test. [Validation](evidence/validation.txt) records master, derivative, candidate and packed Blender hashes. [Original control replay](evidence/control.log) and [candidate replay](evidence/replay.log) check the six original morphs including the untouched grouped curls. New hand controls are driven separately. The clip does not run the original grouped curl on top of them.

The source master is c18d92b1…7564 from edde8714. The [existing study](https://github.com/duffpowell-commits/Honesty/tree/6ce9a056e9bf48713c04b8ac24eb3295529b4f7a/handoff/torque-face-proof) restored 071f6f9e…d98b. The tools folder records the fitting and validation scripts. They use a scratch mini/ folder with that restored GLB as base.glb, and master.glb at scratch root. Run patch.py, export.py, fit.py in that order. Original pose and gesture data remain separate. The Blender file is editable and reopened with packed maps. No independent review, physical phone pass, release or integration.
