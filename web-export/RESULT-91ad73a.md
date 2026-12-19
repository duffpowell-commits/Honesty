# Slop Wars web export: private itch review page

Duff's call (Dec 19, 2026): this build replaces the old 4cd35cb build on the private review page.
This branch only carries the build. No PR, no merge. Nothing here has been published or uploaded.

| | |
|---|---|
| Source | Honesty PR #19, branch `claude/slop-wars-campaign` |
| Source head | `91ad73a6053f4a16db13657435e41448c085062d` |
| Engine | Godot `4.8.stable.official.6b1d9928d` (Linux, headless) |
| Export preset | `Web` in `project/export_presets.cfg`, `--export-release`, `variant/thread_support=false` → template `web_nothreads_release.zip` |
| Build stamp | `91ad73a6053f 2026-12-18` (written by `project/tools/stamp_build.sh` from the clean head; shown in Menu > Settings) |
| Zip | `web-export/slop-wars-web-91ad73a.zip` |
| Zip size | 90,928,593 bytes |
| Zip sha256 | `c6c8ab71974b0e5c6e76347ed307b2e87dde15482ee34f770e4ca7ee001d6af3` (also in `SHA256SUMS`) |

Zip contents (`index.html` at the root, which itch needs):

| File | Bytes |
|---|---|
| index.html | 5,316 |
| index.js | 282,807 |
| index.wasm | 32,012,415 |
| index.pck | 81,820,296 |
| index.png | 21,443 |
| index.audio.worklet.js | 7,298 |
| index.audio.position.worklet.js | 2,968 |

## What I checked, and how

1. **Test suite at the head.** I ran the five test steps from `.github/workflows/build.yml` (`checks` job) locally after `godot --headless --path project --import`. Every one printed its PASS line, and none of the logs has a `SCRIPT ERROR` or `Parse Error`:
   - `tests/campaign_rules_tests.gd` → `CAMPAIGN RULES PASS`
   - `tests/campaign_sim.gd` → `CAMPAIGN SIM PASS`
   - `tests/campaign_dialogue_fit.gd` → `CAMPAIGN DIALOGUE FIT PASS`
   - `tests/episode_rules_tests.gd` → `EPISODE RULES PASS`
   - `tests/campaign_autoplay.gd -- vig 10` → `battles 88, losses 1, SHIP ITs 46, baton passes 21, dual techs 153, lead Lv 30, difficulty normal` / `CAMPAIGN AUTOPLAY PASS (vig)` (325 s, start to credits)
2. **Right template.** `index.wasm` is byte-identical to `godot.wasm` in Godot 4.8's `web_nothreads_release.zip`, and `index.html` has `GODOT_THREADS_ENABLED = false`.
3. **Crew portraits are in.** `project/portraits/{vig,blitzo,torque,claude}.png` are painted 627×627 fox portraits at this head. `campaign/ui.gd` and `fox.gd` preload them, and their paths appear in `index.pck`. Per-mood portraits (`portraits/<id>_<mood>.png`) don't exist yet; the code falls back to the base portrait for those.
4. **Title screen in a headless browser at phone size.** I unzipped the zip and served it from plain `python3 -m http.server`, with no COOP/COEP headers. Then I loaded it in Playwright Chromium (SwiftShader WebGL) at a 390×844 viewport, scale 2, with `isMobile` and `hasTouch` set, and took screenshots at 5, 15, 30, 45, 60 and 90 s. At 5 s the screen was black (still loading). From 15 s on, the title screen shows: the studio office scene with the foxes, the 3 Eyed Fox logo, "SLOP WARS / Episode 1 · We Come in Peace (Probably)", and the New game and The campaign buttons. Over the 90 s: 0 page errors, 0 console errors, 0 failed requests. Canvas was 780×1688 backing, 390×844 CSS.

## What I did NOT check

- The itch.io embed itself: iframe size, fullscreen button, itch's own headers and CDN. Nothing was uploaded.
- Safari / iOS WebKit (Brittany is on iPhone), Firefox, and any real phone. Only headless Chromium with software WebGL.
- Touch input and audio in the browser. I didn't tap anything, and headless Chromium had no audio output.
- Anything past the title screen in the web build, including whether the crew portraits display correctly on the web. The full-campaign autoplay ran in headless Godot, not in the browser.
- Load time on a real connection. The local server took about 15 s to the title screen, with about 91 MB to download.
- Layout note, not a defect call: at 390×844 the title card sits in the upper two-thirds, with empty dark space below it.
- CI on GitHub for this head. These results are from my local run, not a CI run number.

AI-Agent: claude
