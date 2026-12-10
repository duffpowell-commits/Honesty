# Slop Wars episode: five-incident review builds (2026-12-10)

Private review builds of "Slop Wars: We Come in Peace (Probably)". Not for merge, not for public
release, not a jam submission. The frozen three-incident build (`review/slop-wars-episode-b7ddb74`)
and the two earlier fallbacks are untouched.

**For review: the models build, `6e7671c`.** The art lead's QA of the three mob models (art,
contact, rig, mobile) is still pending, so playing it is also how those models get looked at.
The stand-in build `7012161` is the same game without them, kept as the alternative.

## What is here

This branch is the source at `6e7671cd8e652b904195d546b6a165f0217173c0` (head of
`duff/funny-bohr-6bnit9`, draft PR #5) plus this one folder. Two web exports of the same game
code, one commit apart:

| Build | Commit | ZIP | Bytes | SHA-256 |
| --- | --- | --- | --- | --- |
| With the delivered mob models | `6e7671cd8e652b904195d546b6a165f0217173c0` | `Slop-Wars-episode-6e7671c-web.zip` | 28,034,434 | `3b4772411022c5989ad88c483c5c40227b038114bebf11ca2e8a67e827d2ae47` |
| With code-built stand-ins | `701216182035563f93bfcd21a5677ce0de0e4638` | `Slop-Wars-episode-7012161-web.zip` | 17,939,192 | `503ebdb5badd0e7fbca115bacd0d1a454077952fd11e0eb76988942c81e2150b` |

`6e7671c` is `7012161` plus three files and two documentation edits; no code differs. The three
files are the art lead's 768 px reduced copies of Ticket Tick B, Context Leech C and Backlog
Brute B, unaltered (SHA-256 `e6b6cff5...b77c`, `e6d41d5b...921b`, `f29f1d12...904b`, as on the
board at 18:55 UTC). **They are in for QA and are not cleared**: the board says "art/contact/rig/
mobile QA pending".

`SHA256SUMS`: `sha256sum -c SHA256SUMS` from this folder. `captures/`: frames from the `6e7671c`
ZIP in Chromium at 844x390 (`web_*`), and two from the desktop test run (`desktop_*`).

To play: unzip, serve the folder over http (`python3 -m http.server`), open on a phone-sized
touch viewport. Landscape 844x390 is the main layout; portrait 390x844 also works.

## What changed since b7ddb74

Five incidents in order: Gray Patties, False Green, Drift Hydra, Backlog Wave, Scope Creep. The
outage, the Fable return, the finisher and the cleanup are as they were. See
`project/episode/README.md` (running order, rules, sources, known gaps) and
`project/episode/HANDOFF.md`.

## Builder's own checks (not acceptance)

Run on a clean checkout of each commit:

- `tools/episode_checks.sh`: `EPISODE CHECKS PASS` on both. Rules tests, a malformed-save check
  and eleven touch runs: win, lose in each of the five incidents, resume mid-outage, resume in the
  second wave, menu, at 844x390; win and lose at 390x844.
- Prototype suites on both: FOX WALK, FOX CREW, TOUCH RUN (two sizes), LABEL TAPS (four sizes) pass.
- Each ZIP unzipped and opened in Chromium at 844x390: engine up in about 5 seconds, title, opening
  and the first turn of incident 1 reached, 0 console errors. For `6e7671c` a mid-Backlog save was
  written into the browser's storage and continued: the three models draw (capture).
- The best line of play: 170 taps, 36 turns, 127 lines and 1,425 words in the talk strip.

## Not checked, not done

- Nobody independent has reviewed or played either build. No score exists for them. Gate is 8.5.
- Play length with a person. Builder's estimate: 16 to 22 minutes for a first play that reads,
  11 to 15 of them inside the incidents; the brief asks 20 to 30 and 15 to 18.
- A real phone; frame rate with the models (about 105,000 triangles at the fullest wave); sound by ear.
- The Hydra has three heads, not the creative lock's five, and False Green uses a code-built
  board: that art was not reachable from the build session.
- What each mob does each turn in the Backlog Wave is the builder's reading of the lock.
- A Godot export is not byte-reproducible: re-exporting gives a pack a few bytes different. The
  ZIPs here are the ones that were hashed and checked.
