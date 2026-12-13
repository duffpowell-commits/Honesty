# Torque | facial and paw control study • private asset only
Not for merge or publication. No game source changes. Primer: [approved intake](../APPROVED-FOX-RIG-INTAKE.md).

![Blender 4.3.2 neutral, half, closed, oblique; relaxed and curled L/R](torque-proof.jpg)

Top: unlit Blender orthographic material check, shape values 0, 0.5, 1 and oblique 1. Bottom: two paw curls, before and after. Not gameplay, not a Godot pass. Stitched panels **already present in source** read like gloves and conflict with the bare furry paw rule. Do not use these hands in final shots. Small highlights still visible near lateral eye corners; review the lid contour obliquely. Jaw is restrained chin motion and a dark skinned mouth seam, not an oral cavity, visemes or audio sync. 

## Restore in an empty scratch directory
Use Python 3 and the exact source at edde8714f307825a6c54241d551dbb9d42bc7e30 (also in this asset branch at root). From this subfolder, run:

    python3 recover.py ../../Torque-35k-KinemIQ-talking.glb
    blender --background --factory-startup --python proof_blender.py

The compressed patch contains only the new glTF JSON and appended data. recover.py verifies both hashes and never overwrites. Editable equivalent: python3 torque.py ../../Torque-35k-KinemIQ-talking.glb alternate.glb (NumPy, SciPy). Original 13,795,080 bytes SHA256 c18d92b13ca65fff8d7729afeba64892538c5912ebccc3d663dbab0b7bbe7564. Output Torque-35k-closeup-test.glb 15,845,164 bytes SHA256 071f6f9e93ff7dbcd7e2c336380587070a143601f9b8c8a4aa6c1bf9bcc3d98b. Reconstructed hash verified. 

## Contract
- All 25 bones/rest transforms, inverse binds, original skinned vertex data, embedded maps and all 75 KinemIQ_Idle_talking_relative TRS channels retained. No additional bones. Added 1,344 facial triangles for 36,343 total (over 35k; needs optimization or budget approval).
- Independent weights 0–1: JawOpen, EyeLidLeftClosed, EyeLidRightClosed, ThirdEyeClosed, PawCurlLeft, PawCurlRight. Left is character left. Pair all three lids for ordinary blink. Paw curl is grouped flex, not separated digits, grasp or prop contact. Neutral at zero. Keep the body clip as single owner of arm and wrist movement.
- Blender 4.3.2 imported 25 bones and both actions. Explicit Torque_ControlProof action at 24 fps: frame 0 neutral, 12 jaw .909, 20 all lids 1, 35 curls 1, 48 reset. Use as a separate test clip only; not auto-applied. Blender script changes material preview in memory, never saves over the GLB.
- Next: authorized Godot 4.8 workspace to restore from this branch and test morph binding, tracking while talking, rest reset and side-angle coverage. No Godot or mobile pass claimed; no hand redesign or external spend.
