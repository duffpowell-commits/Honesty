# Torque · REVIEWED

[Full-speed portrait clip](ink/stamp.mp4) · [Blank, contact and lift](ink/contact.jpg) · [Godot replay](ink/contact.log) · [Checks](ink/verification.txt) · [Clearance estimates](ink/fit.log)

A 0.2 mm matte sheet rests on the tabletop. There is no pad. The stamp has no die art in the source. The paper shader samples a single bold REVIEWED mask in graphite, centered on the first measured strike. The mask fits inside the decagonal base. It stays in paper coordinates after the tool moves away. The stamp hides the print during contact.

The approved parent is d9322acb651f6403963ca22f2f5044404c40659a. Removing the 25 mm pad lowered contact by 24.8 mm. During transfer, the arm solver turns the hand and stamp together by up to 5.5° for thumb clearance. Finger controls, horizontal path, stroke timing, camera transforms, stamp geometry, stamp colors and rig are unchanged. The authored wrist bend at contact is 9.58°. Contact runs from frame 63 through 69. The fit checks estimate skin clearance from sampled triangles. Glove-like stitching remains unresolved.

Godot 4.8 rendered simultaneous views of the same 133 samples at 30 fps. To reproduce, import the scene as below. Render side and top to the same empty output directory with resolution 1280x1120. Run `python tools/ink_proof.py /absolute/output` to assemble the fixed portrait crops with Pillow and FFmpeg. The 324 × 576 check uses the decoded clip on a computer.

For the pose rebuild, put the parent version of scene/held.json in original.json in a scratch copy, copy scene/torque.glb to mini/base.glb, and run tools/export.py followed by tools/sheet_fit.py. Compare mini/held.json with scene/held.json. Earlier proof files and notes below describe previous versions.

---

# Torque · White paper and graphite stamp

[Portrait comparison](finish/stamp.mp4) · [Contact at frame 66](finish/press.jpg) · [Material](scene/finish.gdshader) · [Godot contact replay](finish/contact.log)

Left shows the preserved motion pass at 0b6a32fe89d458a4e6d023430d7d48546dd64a7d. Right shows the new finish. Both run at 30 fps for 133 frames. The stamp has a graphite body, slate bands and a thin brass accent. The source has one blue pad, so the shader places a matte white sheet on its top face with a 5 mm blue border. No new geometry, animation, camera, rig or fox edits. Glove-like stitching remains unresolved.

Godot 4.8 replay logs matched the prior take for both views. At frames 63–69 the stamp base meets the surface at Y −10 mm, with at least 33 mm nominal clearance inside the white edges. Both columns use the same 356 × 560 crops from 640 × 560 renders, starting at X 20 for side and X 140 for overhead. Across all frames, changed pixels remained at least 44 and 34 pixels from the horizontal crop boundaries respectively. Checked the decoded 720 × 1280 comparison at 324 × 576. No physical phone test.

## Previous motion study

# Torque stamp · Astra 6.3

[Full-speed comparison](astra63/stamp.mp4) · [Pickup, press and set-down](astra63/press.jpg) · [Editable motion](tools/pose.py) · [Godot samples](scene/held.json) · [Checksums](SHA256SUMS)

Each 133-frame take lasts 4.43 seconds at 30 fps. The upper panel shows the original and the lower panel shows the polish. The side view runs first, then overhead. Both use the original Godot cameras. The small draw-back leads into the reach, lateral transfer starts during the eased lift, and the fingers now finish releasing before the paw retreats. The downstroke and contact poses at frames 56–69 match the original. Glove-like stitching remains a separate art blocker.

The private backup branch `assets/astra63-stamp-original` holds fb9674c4cc679dd49b392d8493ca3545c28363dd. The packed Blender asset, GLB, camera script and all 25 bones are unchanged. Motion lives in the Python curves and JSON. The root video, root still, diagnostic path and fixed files, and evidence directory below are original study materials.

Godot 4.8.stable.official.6b1d9928d replayed [before](astra63/before.log) and [after](astra63/after.log). The stamp stayed on the dock through frame 31 and from 100, and seated on the pad at 63–69 within 0.2 mm. Peak elbow step fell from 10.74 to 8.93 mm. Press wrist bend remained 2.45°. The [fit run](astra63/fit.log) estimates 0.29–0.54 mm fingertip gaps over frames 31–99 using the original sampled method. These measurements do not prove continuous skin contact. Rendered offline with Mesa software OpenGL. No device test.

To regenerate the polished take, start from this branch in a scratch copy with NumPy and SciPy. Use the checked-in GLB as the source of the unchanged base positions and binds.

    mkdir mini
    cp scene/torque.glb mini/base.glb
    python tools/export.py
    python tools/fit.py
    cmp mini/held.json scene/held.json
    godot --headless --editor --path scene --import
    godot --headless --path scene --script "$PWD/tools/contact_replay.gd" -- /tmp

Use the side and top commands below for both revisions with separate output folders.

---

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
