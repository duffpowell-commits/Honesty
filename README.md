# Slop Wars round 1 review build (c01495c)

Runtime-only web build for private review. Built from source branch
`claude/project-thread-y86nhj` at c01495c (draft PR #3). Not for publication.

- `Slop-Wars-round1-c01495c-web.zip`: frozen fdb297aa web runtime plus the c01495c `index.pck`.
- `captures/`: the desk upright at 390x844 and sideways at 844x390, with the bigger fox floor.
- `SHA256SUMS`: checksums of every file above.

Round 1 fixes for the a3500a7 review: fox walks always finish (slow frames no longer hang the
crew, plus a 30 s backstop), Verify reads "Waiting" instead of spending Focus when there is
nothing new to check, and the fox floor is bigger (230 px upright, 160 px sideways).

Retest goal: by touch in a browser, play one full incident from the brief to Verify at
Quality 2/2, then the Review and Build stations, Studio phone and Studio map.
