# Blitzo • closed smirk and eased reactions

Private derivative on astra/blitzo-smirk from ce0051ba3ca6eaff266aaefdff38a6b4d7f5ea18. All 18 files matched the parent manifest. Blender 4.3.2 opened the exact ../blitzo-face/Face.blend before edits. Source SHA-256 is 72edb5f561a151a40f7fa779c885564f2504be593696ea5d2742f80550a5392b. Duff's prior movie SHA-256 is 7888fee08974e626abfe41d91509724984c2577e7fc82b8bfd4ad488aaa3d598. Only this directory was added.

## Review

Godot 4.8.stable.official.6b1d9928d, 432 × 768, 30 fps, full speed. Portrait begins at 0 s, three-quarter at 5.87 s, full desk at 11.73 s and actor-facing paper at 17.60 s. The first three views replay the same 176 frames. The last shows frames 60–151. First contact is 18.60 s in that view. The original localized PASSED die and paper shader remain unchanged. First contact at frame 90 activates ink in paper coordinates. The press stays down through 98 and the prop returns to its pad at 132.

Checks.jpg shows the front and both three-quarter angles at frames 0, 38, 90, 108 and 175. The front and angle checks show no protruding tongue or teeth. A dark line remains at the far cheek corner, with a small red edge in the opposite close-up. The added chin surface is smoother than the surrounding painted fur. The original eyelid seam and dark bare-paw material draft still need art review. No added gloves. Ink.jpg shows the blank sheet, contact and reveal.

## Editable controls

TongueTuck on the existing body raises and retracts the tongue and adjacent lower jaw. The small head-weighted LowerLip surface follows the original curved muzzle and turns inward under the upper lip. Its LipSeal control brings it out from inside the head. No original vertices, teeth, tongue, textures or shape targets were removed. The new lip is an overlapping local corrective surface, not a welded talking-mouth rig. Both controls are held at 1 in this shot. To restore the source opening, mute their animation curves and set both to zero before using JawOpen. Intermediate opening poses have not been approved for speech.

Smoothing is confined to the expressive keys and corresponding lid movements. Gaze leads each reaction. The existing blink accents and exact skeleton, digit, grip and prop motion are preserved. The original texture images and 91 exported tracks match. The body shape controls return to baseline by frame 90 and again by 151. See verification.txt for sampled checks and playback.txt for capture logs.

## Reproduce

From here, use Blender 4.3.2 and Godot 4.8 with a display. The proof uses manual fixed steps on software OpenGL. The parent folder remains at the relative path above. The Godot script provides the paper, imprint and props around the exported animated GLB.

    blender -b ../blitzo-face/Face.blend --python-exit-code 1 -P verify.py
    python check_export.py
    bash render.sh
    bash encode.sh

smirk.py optionally regenerates the blend and GLB from the pinned parent. It overwrites outputs in the current directory. This is an isolated visual study, with the inherited 0.80 m desk and 0.75-scale stamp. Fit to the 1.08 m game desk, physical-device performance and independent approval remain open. No game integration or release.
