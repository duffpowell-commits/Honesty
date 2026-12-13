# Vig • two independent eyelids

[Godot motion study](pose.mp4) · [GLB](vig_rig_lidfix_jaw_mainlids.glb) · [Packed Blender master](Vig-main-lids.blend) · [Checksums](SHA256SUMS)

![Open, left wink, right wink, both closed, speech with all three eyes closed, speech with eyes open](eyes.png)

This isolated art study uses Godot 4.8.stable.official.6b1d9928d. No runtime, game changes or baked gestures are included. The GLB adds two separately skinned surfaces of 1,344 triangles each, fitted to the painted eyes. The [binary check](evidence/verify.log) confirms the entire original binary chunk, original material and animation descriptors, skin, weights, binds, third eye and four embedded images survive intact. The Blender 4.3.2 file was imported from the tested export, packed and [reopened](evidence/reopen.log). A future re-export needs its own validation.

## Preview contract

- Start with both MainLidL (+X) and MainLidR (−X) **hidden**. At half closure show that side and set only its HalfClosed weight to 1. At full closure set only Closed to 1. Reverse through half and hide at zero. Use each mesh name as its shape prefix. The tested 30 fps blink uses 0, half, full, full, full, half, 0. The GLB alone does not switch visibility. Leaving the rolled surfaces visible at zero can show through fine seams. Arbitrary slow partial interpolation can reveal an uneven edge.
- Advance the pilot clip first. A single speech owner sets jaw from its rest rotation with local +X opening. The existing Acting overlay at 7a6aa21 requires resetting jaw alone to rest before each apply. A [separate replay](evidence/acting_test.log) peaked at 16.633° and returned to zero with reset. Without reset it accumulated 74.724°. The approved third eye uses its two original blink tracks. In wider moving views a sliver remains visible at closure.
- The [72-frame study](evidence/study.log) samples pilot idle at 30 Hz with a transient upperarm_l, lowerarm_l and hand_l gesture composed from each frame's animated pose. No shoulder or hand skin edits. Gaze and brows remain painted, and no digit joints exist.

## Checks

Source [c856e2a](https://github.com/duffpowell-commits/Honesty/tree/c856e2a3799637038a0affea766930c7568ad475) supplied the approved weighted jaw. [7a6aa21](https://github.com/duffpowell-commits/Honesty/tree/7a6aa21ceb9dcdf9665beffa758c69a9f41fb169) supplied the matching frozen pilot library and Acting comparison. See [import](evidence/import.txt), [tracks](evidence/audit.log), [441 pose comparisons across five clips](evidence/motion.log), [render comparisons](evidence/pixels.txt) and [stills](proof). Both rigs matched at all 26 bones. With the new surfaces hidden, all 15 idle, settle and walk captures, frontal rest, full speech and third-eye closure matched pixel for pixel. The desk projections at 390 × 312 and 844 × 390 matched at rest. With jaw equally open at 17°, closure changed 27 and 81 pixels respectively. These are isolated viewport captures. No physical phone, game integration, performance sign-off or independent review.
