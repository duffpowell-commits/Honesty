# Slop Wars free Verify review build (0b697c5)

Runtime-only web build for private review. Built from source branch
`claude/project-thread-y86nhj` at 0b697c5 (draft PR #3). Not for publication.

One change on top of 54f40c4, the build Torque passed in round 2. 54f40c4 and
`review/slop-wars-round2-54f40c4` are unchanged and stay the safe floor for the jam.

The change (Duff, Dec 10: "Make it free"): tapping Torque's Verify before Vig has written the
brief still says "Verified against what?", but it no longer costs Focus or a turn and does not
start the sync. The button reads "Free" and stays tappable at 0 Focus. Verify after the brief
works exactly as in 54f40c4.

- `Slop-Wars-freeverify-0b697c5-web.zip`: frozen fdb297aa web runtime plus the 0b697c5 `index.pck`.
- `captures/`: the desk after tapping Verify with no brief, upright (390x844) and sideways
  (844x390): Focus 4/4, Turns left 7, Verify reads Free.
- `SHA256SUMS`: checksums of every file above. It is a separate file on this branch, not inside the ZIP.

Retest goal: in a browser at both phone sizes, tap Verify before the brief (the line shows,
Focus and Turns left do not change), then spot check each labeled button by tapping it where it
is drawn (Vig, Blitzo, Torque, Claude, Coffee, Studio phone, Studio map) through the incident and
the release desk, and check the action that fires matches the label.
