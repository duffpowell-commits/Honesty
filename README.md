# Draper | cane cameo proof 01

Private asset-only handoff. Do not merge, publish or use as a build branch. This is a background fox, never a fifth team member. His proposed two-second nod is a pose test, not an approved scene. No game code, competition entry, purchase, or change to the approved sources.

## Recover
[Owner-only source archive](https://drive.google.com/file/d/1EshBkHvt7zAqpXFG12_oPu0OM_vBJmbr/view): 87,222,880 bytes; SHA256 3882bf3044522c6c8678a00f62ef0e07a0c8fd90edb3e22072d8008fd883b5b4 matched the workspace ZIP. Read only these specific members by name; never blindly extract the archive (a path includes a parent directory).
- SHIP-IT-dance-v3.blend: 100,702,573 bytes, c81e39f05bd247fc4ce60568c3ce08ebcad257ed9a1415ac856ce74fe3c79db9. Source of Draper + hand_r cane. No old choreography retained.
- ../draper-cameo/Draper-cameo-35000-rigged.glb: 12,869,424 bytes, 22903ae79a4b052bff43a90855a1ca815a7ca0fc9e7f4930ac0f744c2ab8678e, verified identical to standalone. Provisional bare-paw rig; cane not in that standalone file.

## Derivatives (private Drive, SHA-256 read back)
- [Draper_Cane_Nod.blend](https://drive.google.com/file/d/1xdcA6-2Tc6nmMpahwznyt4WYAaOyPMpo/view?usp=drivesdk), 13371109 bytes, 82d62bcd307d26ccb2eb425d522cc8e697be2378ae40d863e9661984ee3cefdb
- [Draper_Cane_Nod.glb](https://drive.google.com/file/d/1iM5EakfG7nPSS2MrxyMjDWJzROW3HkSB/view?usp=drivesdk), 12936312 bytes, 62b0ce4ad62620c2633e8cb8162f84a1806bd40d16dce43718f9ab0e4cb9d5f0
- [proof.png](https://drive.google.com/file/d/1sM4_yFHdu67muSrjW50WlXudEyRa2z0V/view?usp=drivesdk), 379405 bytes, 2a3e5890de4bfca65a003dcbd6d8700f8f678b29190d4d721b93e63805f17337

Blender 4.3.2 in a fresh working directory: run `blender -b --disable-autoexec -P isolate.py -- /path/to/SHIP-IT-dance-v3.blend`, then `blender -b --disable-autoexec -P readback.py`. Do not overwrite master files. Binary serialization may differ.

GLB independently reopened in clean Blender process, 25 bones, single nod action, 35,000 body triangles plus 620 prop. On frames 1/19/61 the head moves then returns; cane tip within 0.000001 m of floor and knob fixed on hand_r. Readback render checked after removing a Blender-only sphere. Retains original outfit, bare paws and a stationary hand resting over knob, not articulated finger grip. No facial or digit rig, no approval for close-ups. No Godot 4.8 or phone test yet. No reviewer download verified.

Next: authorized workspace must verify exact GLB SHA then play Draper_Cane_Nod in isolated Godot 4.8 at background distance, verify first frame/prop contact and no reset into bind pose. Do not add to gameplay roster or displace core cast.
