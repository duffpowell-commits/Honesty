# Vig jaw • private rig study

[Godot clip, 2.4 seconds](speech-blink.mp4) · [Editable Blender master](Vig-jaw.blend) · [Tested GLB](vig_rig_lidfix_jaw.glb) · [Checksums](SHA256SUMS)

![Five short mouth openings with the original third-eye blink](speech-blink.gif)

This is a silent, isolated Godot 4.8 study. Nothing in this branch installs a character or changes the game. The proof drives the bone in the preview only. No speech animation was baked into the file.

**Integration constraint.** The four older speaking rigs have a lowercase `jaw` keyed in Idle and Celebrate. Frozen Vig had no jaw. The derivative adds `Head/jaw` with the same positive local X opening direction. Zero offset is closed. Use 0–17° from rest. Vig's pilot clips leave this bone unkeyed. Frozen `project/episode/acting.gd` lines 213–236 add speech rotation to the current pose. In a standalone replay with pilot idle, a 0.2 s cue at 30 Hz accumulated 74.724°. **Reset only Vig’s jaw rotation to rest after advancing animation and before applying Acting each frame**, then replay that cue. The isolated reset trial peaked at 16.633° and returned to zero. See [both traces](evidence/acting.txt). No runtime fix is included.

## Inspect the fit

Source, derivative closed, derivative at +17° from left to right.

![Lip detail](evidence/lip-detail.png)

| View | Lid-fixed source | Closed | Open |
|---|---|---|---|
| Front | [Source](stills/base-00-front.png) | [0°](stills/jaw-00-front.png) | [17°](stills/jaw-17-front.png) |
| Left | [Source](stills/base-00-left.png) | [0°](stills/jaw-00-left.png) | [17°](stills/jaw-17-left.png) |
| Right | [Source](stills/base-00-right.png) | [0°](stills/jaw-00-right.png) | [17°](stills/jaw-17-right.png) |
| Portrait desk view | [Source](stills/desk-390x312-base-00.png) | [0°](stills/desk-390x312-jaw-00.png) | [17°](stills/desk-390x312-jaw-17.png) |
| Landscape desk view | [Source](stills/desk-844x390-base-00.png) | [0°](stills/desk-844x390-jaw-00.png) | [17°](stills/desk-844x390-jaw-17.png) |

The desk views reproduce the frozen projection and actor mark in isolation at 0.55 s of pilot idle. Portrait uses the 390 × 312 play area of a 390 × 844 screen. Landscape uses 844 × 390. At default detail, opening changes just 13 and 34 pixels respectively. Readability on a phone and mobile performance are untested.

## Provenance and preservation

Frozen Honesty `acd24326e85ffd0f14a34b50505a78f687699b4e` supplied `project/cast/vig_rig/vig_rig_lidfix.glb` with SHA-256 `8f393f819fee21729941dc5e1f85015893197bfde819f3bd2d49cc9f91f9e0dd`. The tested export was derived directly from that GLB. The packed Blender 4.3.2 master was then made from the export and [reopened at rest](evidence/blender-reopen.txt). A fresh Blender round trip would need a new check.

The painted mouth was opened along the lip and given a recessed lining. No separate teeth were present. The lower muzzle uses 45 weighted surface vertices and 220 lining vertices. Sixteen original positions changed by at most 1.731 mm. Twenty original weight rows changed. The [binary comparison](evidence/source-comparison.txt) covers the untouched surrounding skin, images, logo, lid, original bind matrices and animation data. Godot imports the body and lining with eight influence slots and retains four for the lid and badge.

## Isolated checks

- [Import](evidence/import.txt) and [rig inspection](evidence/audit.txt) in Godot 4.8.stable.official.6b1d9928d. [Motion check](evidence/motion.txt) matched the root and all 25 original transforms over 441 samples of five clips.
- [Rendered checks](evidence/rendered-checks.txt) matched all 15 eye crops across idle, walk and settle poses. [Idle](evidence/idle-eye.png) and [settle](evidence/settle-eye.png) show the original above the derivative. The nose and upper muzzle stayed fixed across the 72-frame close-up. Start and end frames matched.
- Close-ups use full detail. Automatic mesh simplification left white flecks on the closed lid in the wider inspection framing on both [source](evidence/blink-base-05.png) and [derivative](evidence/blink-jaw-05.png). The original third-eye shapes and blink remain intact.
- Run `sha256sum -c SHA256SUMS` in the handoff directory to verify all listed files.
