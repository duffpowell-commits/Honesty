# Vig • one left paw, one sip

[Side-by-side video](one-sip.mp4) · [Godot-tested GLB](grip.glb) · [Packed Blender 4.3.2 master](Vig-paw.blend) · [Isolated study script](sip.gd) · [Checksums](SHA256SUMS)

![Approach, catch, pickup, lift, sip, return and release](sequence.png)

This private standalone Godot 4.8 study starts from [the frozen eyelid derivative](https://github.com/duffpowell-commits/Honesty/tree/a1ddbdc53547e8d9e8f101186d7308c1ad9972bd). It uses a simple unbranded demonstration mug and table. The motion lives entirely in the study. The left video panel is a 390-pixel-wide resample and the right shows the overhead grip. Reviewed key frames in both views and the encoded sip. No phone or game test.

## Controls and preservation

ThumbGripL and FingerCurlL rotate independently under hand_l. The fingers curl as a group. PawSupportL is a child of lowerarm_l. Some original thumb vertices followed the forearm by up to 47%. The proof aligns the helper with the wrist during this gesture to prevent that pull. Leave all three new bones neutral in ordinary clips. No right-hand, texture, topology, shoulder, eyelid or jaw changes.

The rig splits the existing weights locally. At neutral the new bones inherit the transforms of their respective parents. The [data checks](evidence/finaltest.log) verify the original combined weights and embedded data. [441 Godot samples](evidence/motion.log) matched all 26 prior bone transforms. The isolated [idle and walk comparisons](evidence/comparison.txt) at 0.55 seconds differ by 46 and 17 pixels of 460,800 respectively. The pose and silhouette looked unchanged. Each [original and derivative still](proof) is included.

## Contact and limits

Frames 0–21 approach, 21–30 close, 30–90 use a single hand socket, then the cup remains on the table through release. The jaw stays at rest. The two poses at handoff agree with the stationary cup. Start and end frames match exactly. Both main eyelid surfaces are hidden throughout.

The [121-frame trace](evidence/trace.txt) records cup-relative bone transforms. Reconstructed from GLB weights and these matrices, the nearest thumb and finger gaps to the 9 mm radius handle were about 0.12–0.83 mm while held. The sampled muzzle clearance reached 0.25 mm. The grip check includes projected triangle distances against the vertical handle axis. Cup and crossbar checks sample a 12-division barycentric grid per triangle on the relevant surfaces. These are estimates at frame times, without continuous collision detection or GPU skin quantization. I saw no handle slip or obvious cup penetration in the inspected views. The raised elbow shows small sleeve and fur texture breaks. The coffee surface is rigid. There is no liquid simulation, independent digit curl, runtime integration or device acceptance.

To replay, import grip.glb into an empty Godot 4.8 Compatibility project. Run the isolated sip.gd script with a 640 × 720 viewport and an existing writable output folder as its first user argument. The script records both angles. [Video metadata](evidence/video.txt) shows 30 fps playback. Offline rendering does not measure device throughput.
