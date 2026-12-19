# Slop Wars web export: private itch review page (widescreen + approved wide title)

Torque's green light (Dec 19, 5:35 PM CT) after Codex FRESH-EYES REVIEW: PASS at the exact head below.
This build replaces 91ad73a's on the private review page (that one's note is `RESULT-91ad73a.md`). This
branch only carries builds: no PR, no merge to main, nothing published by me. Torque uploads.

| | |
|---|---|
| Source | `claude/slop-wars-campaign` (PR #19 line, draft), merged into this branch unchanged |
| Source head | `42ef45720d87fec9a9906aeae5a27c57d83263d7` |
| Review | Codex FRESH-EYES REVIEW: PASS at that head (PR #19 comment, 2026-12-19 23:33 UTC) |
| CI | Run #12 on that head: `checks` (all five steps), `screens` (incl. 768x400), `android`: all success |
| Engine | Godot `4.8.stable.official.6b1d9928d` (Linux, headless) |
| Export preset | `Web`, `--export-release`, `variant/thread_support=false` → `web_nothreads_release.zip` (index.wasm byte-identical to that template's godot.wasm; `GODOT_THREADS_ENABLED = false`) |
| Build stamp | `42ef45720d87 2026-12-19` (`project/tools/stamp_build.sh` on the clean head) |
| Zip | `web-export/slop-wars-web-42ef457.zip` |
| Zip size | 99,722,788 bytes |
| Zip sha256 | `0a64d5aadd264efdaa9c21c2dbcfb07b11b1415291bacda5044ad2e41507fd51` (also in `SHA256SUMS`) |

Zip contents (`index.html` at the root):

| File | Bytes |
|---|---|
| index.html | 5,316 |
| index.js | 282,807 |
| index.wasm | 32,012,415 |
| index.pck | 90,643,736 |
| index.png | 21,443 |
| index.audio.worklet.js | 7,298 |
| index.audio.position.worklet.js | 2,968 |

The pack is about 9 MB bigger than 91ad73a's: the two approved widescreen title paintings
(`title/wide_16x9.png`, `title/wide_ultra.png`). The old wide key art (`title/key_art.png`) is not in it.

## What I checked

1. Tests at the head: CI run #12 (above). Locally at the same head, `tests/title_layout.gd` passed at
   390x844, 768x400, 844x390, 1920x1080, 2340x1000, 2400x1080 and 1280x800, and failed as it should when the
   painting was moved up 200 units at 2340x1000 (scratch change, never committed).
2. The pack holds `title/wide_16x9.png`, `title/wide_ultra.png`, the crew portraits and the stamp.
3. Browser: the zip unzipped and served by plain `python3 -m http.server` (no COOP/COEP headers), loaded in
   headless Chromium (SwiftShader WebGL) as a touch phone, screenshots at 15 s and 25 s:
   - 390x844 (upright): the title is the card over the office scene, unchanged. 0 page errors, 0 console
     errors, 0 failed requests.
   - 844x390 (sideways): the approved painting is the whole backdrop, lettering and all five foxes whole,
     with the episode line and New game / The campaign / Settings over the table. 0 page errors, 0 console
     errors, 0 failed requests.

## What I did NOT check

- The itch.io embed (iframe size, fullscreen, itch's headers); nothing was uploaded by me.
- Safari / iOS, Firefox, a real phone, a real rotation, touch input, audio.
- Anything past the title screen in the browser (the campaign's wide screens are covered by CI `screens`,
  in Godot, not in a browser).
- The title with a save present (Continue makes four buttons in the row).
- Load time on a real connection (about 100 MB to download).

AI-Agent: claude
