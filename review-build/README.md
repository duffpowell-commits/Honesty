# Slop Wars episode: review build b7ddb74

Private review build of "Slop Wars: We Come in Peace (Probably)", the Honest AI Jam episode.
Not for merge. Not for public release. The earlier fallbacks (`review/slop-wars-round2-54f40c4`,
`review/slop-wars-freeverify-0b697c5`) are untouched.

## What is here

- This branch is the source at `b7ddb74b65ac29d8ea298efd5e561847b5f543d1` (same commit as the head
  of `duff/brave-archimedes-tvpjyi`, draft PR #4) plus this one folder.
- `Slop-Wars-episode-b7ddb74-web.zip`: the web export of that commit. 17,855,797 bytes,
  SHA-256 `d19a9c7083e55be60b77c813a4736109d80be1e7a139ffea57b4032c05466c0c`.
  Inside it, `index.pck` is 7,767,996 bytes, SHA-256
  `67fb6cbd5bb6bb7ae9adaebb6d92824186b5ca8cdcb51a6e067226a942830e91`.
- `SHA256SUMS`: check with `sha256sum -c SHA256SUMS` from this folder.
- `captures/`: three frames from this exact web build in Chromium at 844x390.

To play: unzip, serve the folder over http (for example `python3 -m http.server`), open it on a
phone-sized touch viewport. Landscape 844x390 is the main layout; portrait 390x844 also works.

## Review status

Three independent reviews (fresh reviewers, not the builder) of earlier commits:

| Commit | Score | Note |
| --- | --- | --- |
| `a11ae27` | about 6.5/10 | one blocker (web freeze), since fixed |
| `7f3df61` | about 7/10 | no blocker |
| `a27a8dd` | about 7.3/10 | no blocker, one major defect (fast taps through the outage scene landed on Coffee) |

The gate is 8.5. `b7ddb74` fixes that major defect and some small items and has **not** been
independently reviewed or played by a person. The last reviewer's view was that 8.5 is not
reachable against the brief as written without new content: a first play is about 9 to 14 minutes
in all against a brief of 20 to 30.

Builder's own checks on `b7ddb74` (not acceptance): `tools/episode_checks.sh` ends
`EPISODE CHECKS PASS` (rules plus eight touch runs); the prototype suites pass (FOX WALK, FOX CREW,
TOUCH RUN, LABEL TAPS); this web build survived six leave-to-title-and-return cycles in Chromium
with 0 freezes and 0 console errors.

Not checked: a real phone, sound by ear, play length with a person, and whether fast tapping
through the outage scene is now harmless (it follows from Coffee needing two taps; nobody has
re-run that test).

Known gaps are listed in `project/episode/README.md`.
