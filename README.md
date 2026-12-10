# Slop Wars round 2 review build (54f40c4)

Runtime-only web build for private review. Built from source branch
`claude/project-thread-y86nhj` at 54f40c4 (draft PR #3). Not for publication.

- `Slop-Wars-round2-54f40c4-web.zip`: frozen fdb297aa web runtime plus the 54f40c4 `index.pck`.
- `captures/`: the desk after Vig's brief upright (390x844) and sideways (844x390), and the
  release desk and SHIPPED screens upright.
- `SHA256SUMS`: checksums of every file above. It is a separate file on this branch, not inside the ZIP.

Round 2 fix for the round 1 review (taps fired the wrong action): every desk action used to move
the buttons (sideways the meter grew a line after Vig's brief and pushed the deck down a row;
upright the speech above the buttons changed height each turn). The meter, four jobs, coffee,
Studio phone and Studio map now sit in a fixed panel that never moves while you play: the right
half sideways, pinned to the bottom of the screen upright. Upright the Studio map is fully on screen.

Retest goal: by touch in a browser at both phone sizes, tap each labeled button where it is drawn
(Vig, Blitzo, Torque, Claude, Coffee, Studio phone, Studio map) through the incident and the
release desk, and check the action that fires matches the label.
