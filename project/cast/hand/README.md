# Hand-built foxes

Torque, Vig, Blitzo, Claude and Draper, modelled in code (Blender's Python module) to match the approved designs.
No mesh or paint is copied from the approved rigs; the one picture reused is the studio logo on Vig's medal.

- **Draper:** no approved rig exists. His design comes from the title painting (`title/wide_16x9.png`, far right), on Vig's
  skeleton. The scarf is Duff's pick (Dec 22). He is in the campaign only.
- **Skeleton:** the approved 25 bones, same names, positions and rotations. No face bones yet.
- **Default face:** mouth shut, calm. No clip moves it; `episode/hand_face.gd` does in play (GPT's face driver): the mouth follows
  the words, moods lean on the brows and lips, and it goes back to rest after each line.
- **For the animator:** every head is cut along the lip line, with teeth, a tongue and the inside of the mouth
  behind it. Shape keys, all at 0: `jaw_open`, `bare`, `smile`, `frown`, `snarl`, `brow_up`, `brow_down`,
  `brow_sad`, `blink`, `tongue_out`. Use them or replace them with face bones.
- **Earrings:** gold hoops on Torque, Vig and Blitzo; on Claude a steel hoop with a brass nut and a small brass hoop. Each
  wire goes in the front of the ear, over its edge and hangs. They are part of the head mesh and move with it.
- **Clips:** `idle`, `chat` (one gesture each), `walk` (in place, 0.907 m/s), `talk_kinemiq` (the approved
  rig's own talking clip, unchanged).
- **Paws:** relaxed, fingers curled (no finger bones). Four more shape keys, driven by `episode/acting.gd`: `open_l`,
  `open_r` (a flat, open paw), `point_l`, `point_r` (one finger out).
- **Cuffs:** Torque's, Vig's and Claude's turned-back cuffs sit just below the elbow and follow the forearm.
- **After rebuilding a model**, from `project/`, once each and in this order:
  `python3 tools/rig/relax_hands.py cast/hand/<fox>.glb <size>` (1.03 Vig, 1.0 Draper, 1.05 the other three), then
  `python3 tools/rig/ride_cuffs.py cast/hand/<fox>.glb <metres>` (0.085 Torque, 0.07 Vig and Claude; not the others).
  Vig only: `python3 tools/rig/vig_third_blink.py cast/hand/vig.glb` (below).
  Then `python3 tools/rig/split_shapes.py cast/hand/<fox>.glb`: the shape keys go on a face mesh and a paws mesh, so the
  other 90% of the points aren't stored again for each of them. `tests/fox_parts_tests.gd` fails if it's forgotten.
  Last, all but Vig: `python3 tools/rig/soft_ears.py cast/hand/<fox>.glb`, which lays the fur in the ears down. Standing up
  it looked like teeth from the side. The same test fails if it's forgotten.
- **Arms in play:** `episode/acting.gd` poses the whole arm over `idle` and `walk`. `chat` and `talk_kinemiq` aren't used:
  they hold the arms out. The poses are in `episode/arm_poses.gd`, which `tools/rig/solve_arm.py` writes: each one is solved
  for each fox, because Torque's forearm is 0.165 m and Vig's 0.288. `tests/fox_arms_tests.gd` checks them, and doesn't
  replace looking at every pose close up.
- **Textures:** colour 2048 JPEG, normals 1024 PNG. Both import lossy (0.9 and 0.95): keep those settings on a new one.

The campaign (`campaign/arena.gd` `RIG`) and the prologue (`episode/stage.gd`) both use these. The approved rigs
stay in the repo, out of the export.

Vig has an eleventh shape key, `third_blink`: his third eye alone, cut from `blink`. The prologue plays the approved
third-eye blink on it. `tools/rig/vig_third_blink.py` adds it after a rebuild, before the split: the split model is refused.
