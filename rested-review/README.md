# Vig · supported rest

[Portrait take](take.mp4) · [Side diagnostic](angle.mp4) · [Editable source](../opening) · [Checksums](SHA256SUMS)

The arm on screen right is Vig’s anatomical left. His lowered shoulders and tucked elbows keep his free right paw resting on the desk. The held cup still follows the approved trajectory.

![Rest and lift, previous and revised in pairs. Front above, side below.](evidence/sleeve.jpg)

Each row shows old rest, new rest, old lift and new lift. The top row looks from the portrait angle and the lower row from the side.

![Bind pose, unlit old bend, pose only, final bend and free paw](evidence/diagnosis.jpg)

From left to right, the original bind pose shows the natural cream underside, the unlit old lift still shows breaks, and the first pose-only test still exposes irregular sleeve and forearm patches. The last two panels show the corrected bend and the supported paw. The preliminary pose-only test had a deeper elbow tuck than the final take.

The fur and coat share a single textured surface. Uneven skin weights pulled neighboring boundaries apart under flexion. Six nearly coincident pairs in the left forearm sample showed a maximum separation of approximately 10.7 mm in the previous lift and 0.70 mm after the change. That is a sample, not a watertight mesh guarantee. Fine flecks and an uneven cuff edge remain at close range. Further seam reconstruction is outside this pass.

The derivative changes only primary joint indices and weights around both elbows and forearms, with a gradual transition back to the original weights. Geometry, UVs, textures, animation data, skeleton, and grip controls are unchanged. weights.py rebuilds the GLB from the previous proof using NumPy and Git. Run it from this directory with full history and compare rebuilt.glb with ../opening/grip.glb. The local rebuild matched byte for byte.

## Checks

Source acbfe35f20f0efdb462fdfeffbd67a947938340a descends from 48c5ca17e42f60ce1f3f842ed0600a64a56c13e2. The prior review directories and Web ZIP still describe their original versions. For this standalone desktop pass Godot 4.8.stable.official.6b1d9928d rendered the preview with synthetic touch input at frames 51 and 230. Both silent clips run 256 frames at 30 fps, 8.533 seconds, 390 × 844. Only the diagnostic cameras differ.

From opening/ run
```
godot --headless --editor --import
godot --headless --script tests/verify.gd -- "$PWD/../sip-polish-review/trace.txt"
```
The 121 samples match the prior hand, thumb, curl, head, jaw and support transforms relative to the mug within 0.00001. The mug returns to its original desk transform. The jaw stays closed through the sip. Normal completion and nine Skip timings all return the same revised resting pose, planted mug and single exit.

From this directory run sha256sum -c SHA256SUMS, python audit.py and python samples.py with NumPy and SciPy. At the 121 sampled poses the lowest right paw vertex over the desk stayed 0.055–0.093 mm above it. The projected thumb clearance to the handle axis less its 9 mm radius was 0.077–0.739 mm during the hold. The contact script treats off-chain bones as resting, while audit.py uses the full bone trace. These are sampled CPU estimates. Subframe collisions, exact GPU surface clearances, physical phone playback, independent review and gameplay integration remain unverified.
