# Blitzo • isolated acting-control proof v1

Private asset branch only. Not gameplay, not approved, not for merge or release.
Base: approved inventory 503d697b79877f0bc99f800a27ecef52ee406f3d. Exact 13,371,116 byte master present in branch root (SHA-256 0c776d022da5f4f5a97c38f5ebd027995565d6f115b4c46a9bfb9cfddfddb802).

From the root of a clean asset checkout:
```
cd handoff/blitzo-controls
python3 restore.py
# Optional: blender -t 2 -b --factory-startup -P verify.py
```
The delta adds only the new GLB header, JSON and appended buffer. The entire approved original binary payload (mesh, bind, animation, all textures) is reused byte-for-byte. Expected output: Blitzo-controls-v1.glb, 15,013,908 bytes, SHA-256 b44a7fe354f8646e7b9bc1b0f1a3230cb4a884e98c2af6e1c6dd92692ecc7bd8. Editable generator: make.py, Python 3 with NumPy, taking the master filename as argument. Use restore for byte-for-byte transfer. Keep isolated from project source.

Blender 4.3.2 imported all 25 joints, KinemIQ_Idle_talking_relative and six independent [0,1] blend shape controls. Contact sheet: open, .55, closed / closed at angle, left paw rest and curl. Rest-pose renders only; no game footage. EyeLidLeftClosed, EyeLidRightClosed and ThirdEyeClosed are on a new Head-skinned BlitzoLids surface (2,304 extra triangles). JawOpen on the body lowers the pre-existing open muzzle/tongue area (239 affected vertices); it does not close the mouth or provide phonemes. PawCurlLeft and PawCurlRight on the body give a light aggregate curl (502 and 442 vertices), NOT independent finger or thumb bones. Both hands have existing wrist bones; four long fingers and an opposed thumb visible on the left. No gripping or stamp/cup contact claim. Use an additive arm pose over the idle instead of replacing the 75 original body channels; this proof does not add a pose clip.

**Art conflict:** existing master shows dark stitched glove-like markings and fasteners, against the bare furry paw direction. No repaint here. Needs separate approved correction before hand close-ups. Do not touch the existing cabinet animation.

**Next:** verify Godot 4.8 import on the exact reconstructed derivative, test each lid through the head animation and portrait camera, watch for seams, lid clearance and paw creases. Godot, game integration and independent phone tests pending. No spend or publication.
