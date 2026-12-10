# Slop Wars episode: fix round 1 review build (2026-12-10)

Private review build of "Slop Wars: We Come in Peace (Probably)". Not for merge, not for public
release, not a jam submission. The earlier review branches (`6e7671c` with `7012161`, `b7ddb74`,
`0b697c5`, `54f40c4`) are untouched.

## What is here

This branch is the source at `4cd35cb084b9425b0db820c642321a1df24226fa` (head of
`duff/funny-bohr-6bnit9`, draft PR #5) plus this one folder.

| Build | Commit | ZIP | Bytes | SHA-256 |
| --- | --- | --- | --- | --- |
| Fix round 1, with the delivered mob models | `4cd35cb084b9425b0db820c642321a1df24226fa` | `Slop-Wars-episode-4cd35cb-web.zip` | 28,041,912 | `2f75799028b1d6d8958f937e5e0877a013d2f9c871193bb7641148cd6c79273a` |

`SHA256SUMS`: `sha256sum -c SHA256SUMS` from this folder. `captures/`: frames from this ZIP in
Chromium at 844x390.

To play: unzip, serve the folder over http (`python3 -m http.server`), open on a phone-sized
touch viewport. Landscape 844x390 is the main layout; portrait 390x844 also works.

## What changed since 6e7671c

Two commits, code and documents only. The three mob model files are the same files as in
`6e7671c`; the art lead's QA of them is still pending and needs a reviewer other than their author.
This round answers the three code points of the 20:40 UTC scope check; the art gaps were out of
scope and are unchanged.

1. **Coach.** After the patty tutorial the coach line says how things stand and names no fox and
   no job. One wrong call in an incident earns a pointer (where to look, still no fox or job);
   only a second wrong call there gets the answer.
2. **Finale.** The release is eight calls: which fox goes next (one order works), then that fox's
   own question, which is its incident's lesson asked once more. It can be lost: incidents closed
   without a wrong call buy one to three spare wrong calls, and one more than that slips the
   release, which then starts again. Earlier play shows in the number of spare calls, in a green
   "As this morning" mark on a fox's right answer when its incident was closed clean (Torque's is
   withheld if the false green was shipped), and in four lines.
3. **Play time.** The release adds eight decisions and about a minute. A play clock now records
   the whole run and the time at the controls, and the SHIPPED card shows both. Nothing else was
   lengthened.

Detail: `project/episode/README.md` (rules, checks, known gaps) and `project/episode/HANDOFF.md`.

## Builder's own checks (not acceptance)

On a clean checkout of `4cd35cb`:

- `tools/episode_checks.sh`: `EPISODE CHECKS PASS`. Rules tests, a malformed-save check (now also
  bad values in the two new records), and thirteen touch runs: win, lose in each of the five
  incidents, resume mid-outage, resume in the second wave, menu and the new `slip` run at 844x390;
  win, lose and slip at 390x844. Every turn after the tutorial the runs check which step the coach
  is on against the wrong calls made. `slip` uses up the spare calls, takes the retry and ships.
- Prototype suites: FOX WALK, FOX CREW, TOUCH RUN (two sizes), LABEL TAPS (four sizes) pass.
- The ZIP in Chromium at 844x390: engine up in about 4 seconds, title, opening and the first turn
  of incident 1 reached, 0 console errors. A save at the release was written into the browser's
  storage and continued: the release was played to the SHIPPED card, 0 console errors (captures).
- The best line of play: 176 taps, 36 turns plus the release's eight calls, 133 lines and 1,499
  words in the talk strip. With every tap made at once its play clock reads 4:55 at the controls
  of 6:54 in all; that is animation and waiting, not a person's time.

## Not checked, not done

- Nobody independent has reviewed or played this build. No score exists for it. Gate is 8.5.
- **Play length with a person.** Builder's sum: roughly 12 to 17 minutes at the controls and 18 to
  25 in all; the brief asks 15 to 18 and 20 to 30, so a quick player is still under it. One human
  play settles it: read "At the controls" on the SHIPPED card.
- **The release's questions, answers and lines are the builder's writing** and have not been
  approved line by line. The same goes for the coach's new lines.
- A real phone; frame rate with the models (about 105,000 triangles at the fullest wave); sound by ear.
- Art, unchanged and out of scope this round: the Hydra has three heads, not five; False Green
  uses a code-built board; Scope Creep is the printer, not the approved master; the mobs have no rig.
- A Godot export is not byte-reproducible: re-exporting gives a pack a few bytes different. The
  ZIP here is the one that was hashed and checked.
