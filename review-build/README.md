# Slop Wars on Godot 4.8: frozen private candidate 00814da

Built in task "Build the Slop Wars episode on Godot 4.8" (Dec 11, 2026). Not pushed, not released,
not reviewed. Nothing here is a review verdict.

- Source: honesty, local branch `claude/project-thread-crna44`, head `00814da` (from `4cd35cb`).
  Branch `claude/project-thread-crna44` @ 00814da on GitHub.
- Engine: Godot 4.8.stable.official.6b1d9928d, official Linux editor + export templates from the
  godotengine GitHub release `4.8-stable`, SHA-512 checked against its SHA512-SUMS.txt
  (editor zip 3b56f9fe..., templates 1a9f1180...).
- Artifact: `review-build/Slop-Wars-g48-00814da-web.zip`, 48,273,717 bytes,
  SHA-256 e7c93a32afcab2da8ebad7215ead36bfa83bbf03ef61a1aeed9d7df6844c6430.
  Exported headless with preset "Web" from a clean clone of 00814da after a fresh import.
  Per-file hashes: web-files.sha256. index.pck 38,835,048 bytes.
- Tests on the clean clone (logs here): `tools/episode_checks.sh` EPISODE CHECKS PASS (rules, bad save,
  13 touch runs at 844x390 and 390x844: win, five loses, two resumes across reload, menu, slip);
  FOX WALK PASS; FOX CREW PASS; tools/perf_stage.gd PERF PASS (worst 166,786 visible triangles,
  Scope Creep battle, of a 300,000 budget; frame times are a software renderer, not a phone).
- Play clock from the win runs: 285 s at the controls / 378 s total (844x390) and 296 / 417 s
  (390x844), simulated with instant taps: not a person's time.

## Not checked
- The Web build in a browser (this sandbox cannot download a browser), any phone, any person's play.
- An APK (no signing route without making a key; the repo rules forbid that).
- Play length at a person's pace (target 15-18 min at the controls).

## Known limitations
- Fable is Vig's 35k model on an automatic rig (distance weights), copying Claude's skeleton; no face
  bones weighted; feet can slide; realistic proportions beside the chibi cast.
- Scope Creep and the three mobs are unrigged models moved as a whole.
- Hydra wrong emblem is the drawn approximation, not the rejected Fable v1 screenshot.
- Theme loops alone; no combat variation was delivered.
- Studio wordmark reads "3i'd Fox Studios" per the Creative Lock; not changed.

## What is in this folder
- `Slop-Wars-g48-00814da-web.zip`: the frozen Web build (the file to hand on; exports are not
  byte-reproducible, so re-exporting gives a different pack hash).
- `SHA256SUMS`: the ZIP and each file inside it.
- `captures/`: engine renders from the touch runs (`*_844x390`, `*_390x844`) and the boss/rig look
  renders. Engine renders under Xvfb, not browser or phone screenshots.
- `logs/`: every check's log from the clean clone.

Push for review was Duff's call in the task thread, Dec 11 02:06 UTC. This is a candidate for an
independent reviewer (Torque) and Duff's own play; it is not a verdict, a release or a jam entry.
