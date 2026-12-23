# T-057 four-fox opening (builder candidate)

Duff, Dec 13 13:37 UTC: "Start it". Built from the Vig pilot source acd24326 (Torque scoped PASS on
79f389b8); the pilot, its ZIP and PR #11 are unchanged. Builder evidence only, not a review.

## What changed
- Blitzo, Torque and Claude stand on their approved rigs from Honesty `assets/fox-rigs-approved` @ edde8714
  (manifest 503d697), copied unchanged into `project/cast/rigs/`:
  Torque 13,795,080 B c18d92b13ca65fff8d7729afeba64892538c5912ebccc3d663dbab0b7bbe7564,
  Claude 14,010,512 B d6c9e506bf0c1978c3e7c92d8cd5fa0e7ccf969ca1dbe1950d344d34d113a08e,
  Blitzo 13,371,116 B 0c776d022da5f4f5a97c38f5ebd027995565d6f115b4c46a9bfb9cfddfddb802.
  Own textures, no cast paint or shoulder patch. Nothing re-baked, re-rigged or generated.
- `fox_walk/rig_mover.gd`: their mover. Each rig carries only its own talking idle (2.97 s), played back and
  forth. The floor offset is measured from each rig (lowest ankle in its idle plus ankle height above the sole).
  With no walk clip, a move is a cut to the next spot (never a slide). When the studio's walk clips land,
  `walk_inplace` in a delivered library makes the fox walk the same way Vig does (one movement owner).
- Acting layer on for all four (same bone map as Vig). Claude's outage tints his own texture gray.
- Fable is rigged to the cast skeleton, so it now stands on a hidden cast Claude at Claude's spot and mirrors
  Claude's acting while Fable shows.
- Vig is unchanged from the pilot (VIG RIG PASS, VIG BLINK PASS).

## Builder checks on this source
FOUR FOX PASS (29; seen red: floor offset 5 cm low fails the paw checks), VIG RIG PASS (31), VIG BLINK PASS,
FOX WALK PASS, FOX CREW PASS, EPISODE CHECKS PASS (rules, bad save, 13 touch runs at 844x390 and 390x844).

## Known gaps
- Torque, Claude and Blitzo don't walk or turn: they cut between spots until walk clips are delivered.
- Their talking idle is played back and forth because it doesn't loop cleanly.
- Fable's own acting now comes from the hidden cast Claude (same gestures), not from Claude's new rig.
- No phone, no independent review.
