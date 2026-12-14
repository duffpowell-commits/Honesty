# Slop Wars · round 1 review build (ed79dcf + Gate 2 loader)

Private review build for the playtest. Not for itch, the jam page or any public link. Nothing submitted. Do not merge.

| | |
|---|---|
| Source | Honesty `ed79dcf37504c17d62383a86ccfd76752b2fdc3f` (PR #16 head, `fix/round-1-gate2`, untouched) |
| Engine | Godot 4.8.stable.official.6b1d9928d, editor + Web templates checked against the release SHA512-SUMS; Web release, single-threaded |
| Build | clean checkout, `--import`, `tools/stamp_build.sh` (stamp `ed79dcf37504 2026-12-14`), `--export-release Web` |
| Loader | Gate 2 Retry loader (from fa62e368), applied as `loader/*.patch` |
| ZIP | `Slop-Wars-round1-ed79dcf-loader-web.zip` |
| Size | **90,238,248 bytes** |
| SHA-256 | **`17feba0ed337f213f0a54d0cd73f76d6949d6a5d49f133942d3c6e547aa862e0`** |

Check it: `sha256sum -c SHA256SUMS` in this folder.

## This hash replaces cb2d39d6

The earlier round-1 ZIP (`Slop-Wars-round1-ed79dcf-web.zip`, 90,216,909 B, SHA-256
`cb2d39d6d1b1e693d42b7896eb76dec31299c90bbd183588c5edc64cd49e84cd`) is **superseded by this one**, for two reasons:

1. It cannot be recovered. It existed only in a closed build session and was never pushed.
2. It shipped Godot's stock `index.html` / `index.js`, not the loader Torque passed at Gate 2. Adding that loader
   changes those two files, so no ZIP with the loader could ever hash to cb2d39d6.

Godot Web exports are not byte-identical from run to run, so the pack here also differs in bytes from the lost
one. Its size is the same (index.pck 81,014,052 B), and it carries the same stamp.

## What's in the ZIP (7 files)

| SHA-256 | bytes | file | vs Gate 2 ZIP fa62e368 |
|---|---:|---|---|
| `9563a71c…74a9` | 2,968 | index.audio.position.worklet.js | identical |
| `5b476a9c…a2a3` | 7,298 | index.audio.worklet.js | identical |
| `5a48ce0e…b64f` | 7,105 | index.html | Gate 2 html; only the pack size in GODOT_CONFIG differs (81014052 vs 81018140) |
| `f2fe8da4…c0da` | 284,885 | index.js | **identical** (the Gate 2 loader) |
| `5c0f69bb…cc61` | 81,014,052 | index.pck | new: round-1 game, stamped ed79dcf |
| `3cb4495c…0e0e` | 21,443 | index.png | identical |
| `ff9a6dd1…57d0` | 32,012,415 | index.wasm | identical (same engine) |

Full hashes are in the receipt comment on PR #16 and are easy to recompute from the ZIP.

## How the loader was carried forward (and why that's provable)

- Gate 2 ZIP: `duffpowell-commits/slop-wars-private-review` @ `04fe747e`, `deliveries/t057-b3db619/Slop-Wars-b3db619-loader-web.zip`,
  SHA-256 `fa62e3687369cec45b4ced9ba48d0e8be5269211387b56133813a555c074bd56` (re-hashed here: match).
- Its base, the stock b3db619 export, is `Slop-Wars-loadsize-b3db619-web.zip` (f36366b3…, on `claude/slopwars-load-size`).
  Only `index.html` and `index.js` differ between the two. `loader/*.patch` is exactly that diff.
- This round-1 export's stock `index.js` is byte-identical to the b3db619 stock one (c430d0e8…). The patch applies
  cleanly and gives `index.js` = f2fe8da4…, the same bytes Torque passed. The patched `index.html` differs from
  Gate 2's only in the pack size.
- Behaviour (from the Gate 2 manifest): separate download / startup progress, a 20 s no-progress timeout per file,
  a 60 s startup timeout, and one explicit Retry (a second failure ends without another button).

## Checks run on this build

Everything below runs headless on a 2-core cloud box with a software renderer (llvmpipe / SwiftShader). It is not a phone.

- **Pack, the exact `index.pck`** (`checks/pckruns14.sh`): 14 touch runs (the 13 in `episode_checks.sh`
  + menu portrait) and bad save: **PCK RUNS PASS**.
- **Opening framing on the pack:** 390x844 PASS. 844x390 **failed once**, right after the touch runs, on
  `"Torque: They put 'probably' in writing…" stays up across a cut`. It then passed 2/2 on the pack, plus PASS in
  both orientations with `--fixed-fps 60`. Diagnosis: the test flags a "cut" when the camera jumps > 0.3 between
  two frames and no tween is running on either. At `time_scale 3`, a long software-rendered frame (measured
  0.37–0.41 s under load) lets a camera *move* start and finish inside one frame, so it reads as a cut. With the frame
  step pinned, the source passes 2/2 too. This is a test-timing weakness, not a build difference. It is flagged
  for the reviewer; PR #16 is frozen, so the test was not changed.
- **Stamp inside the pack:** `res://build_stamp.txt` = `ed79dcf37504 2026-12-14`.
- **Headless Chrome on the extracted ZIP**, served over HTTP (`checks/serve.js`, `checks/browser.js`):
  - Launch at 390x844: engine started after 19.9 s, loader overlay gone, 0 page errors, title card with New game
    (`captures/browser_launch_390x844.png`).
  - Stall: index.pck goes silent after 4 MB. After 21.3 s the page shows "No progress for 20 seconds downloading
    the game data. Check your connection and try again." with a **Retry** button
    (`captures/browser_stall_retry_390x844.png`).

## Not checked

Any phone (the Galaxy is Duff's), a real network, pressing Retry, play past the opening and Incident 1's lead-in in
the browser, and play length. No independent review: this is builder evidence, not a PASS.
