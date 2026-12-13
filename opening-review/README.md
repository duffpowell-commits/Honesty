# Quiet morning

[Watch the silent 8.53-second portrait take](quiet-morning.mp4) · [Standalone Web ZIP](quiet-morning-web.zip) · [Editable Godot project](../opening) · [Checksums](SHA256SUMS)

![Quiet morning, standalone browser capture](evidence/first.png) ![Nobody touch anything, standalone browser capture](evidence/second.png)

Source commit `f1ab8ce093bc35e6358dfb9aed14b24e0855987b` on the approved [16f7d9f proof](https://github.com/duffpowell-commits/Honesty/tree/16f7d9f57f725332107a68c3c1b582191aa80ef5/paw). The GLB is byte-identical. The proof table, mug, lighting, framing, arm and finger math are preserved. The original sleeve texture breaks and rigid coffee surface remain. The sip stays silent with jaw shut. Speech uses the existing local X jaw convention and text-length timing, composed from rest. No new audio or other acting.

## Try this standalone scene

Serve the extracted ZIP over localhost and open index.html. Tap the first line to let Vig take the full four-second sip. Tap the second line for 0.85 seconds of silence, then the preview ends. Skip works from the first line, during motion, on the last line and during silence. Replay creates a fresh instance. These are local preview controls.

[Chromium touch run](evidence/browser.log) on the exact exported files used 390 × 844, then 844 × 390. Normal completion, Replay, mid-sip Skip and landscape Skip each reached one handoff with mug planted and jaw shut. [Godot 4.8 checks](evidence/verify.log) matched the 121 recorded cup-relative transforms for ten monitored bones, checked jaw rest through the sip, and compared all 29 final bones after ordinary completion and nine Skip timings. No audio nodes or active clip players were found. The [recording](evidence/record.gd) is a separate fixed-step desktop capture of the same preview at 390 × 844 with injected touch events. No physical device or independent reviewer pass. No production game test.

Use the project from a fresh checkout with Godot 4.8.stable.official.6b1d9928d. From opening/, run `godot --headless --editor --import` and `godot --headless --script tests/verify.gd -- "$PWD/../paw/evidence/trace.txt"`. Verify SOURCE.sha256 from the repository root, and SHA256SUMS from opening-review/.

## Handoff for the episode owner

Read-only insertion reference is 7a6aa21, project/episode/episode.gd opening(), lines 888–942. The gameplay owner should reconcile against their current branch before wiring.

1. Keep the existing dress, desk shot and arrival. Let the mover finish settling before starting the sip, or call stage.vig_settled() on interruption. Do not run Acting, the cinematic mover and this study on the same skeleton. Give quiet_morning.tscn a separate viewport and keep the game actor out of frame while the insert owns the shot.
2. Replace the one combined Vig line with this beat. Leave preview.tscn and preview.gd out of the episode. Route the existing HUD advance and Skip once to advance() and skip(). Read words() initially and on changed. Do not also call say(), start an extra audio player or reuse a queued tap on the next line.
3. On finished(skipped), dispose of the private viewport and give the settled stage actor and HUD control back. The study always ends on the approved planted pose and stops processing. For normal continuation, move the original Blitzo stamp_up / stamp_down / think sequence from line 894 to this cut once, then resume at the existing “No bugs since nine” line. That actor and cue belong to the episode and are outside this proof.
4. For full-opening Skip, retain the host skipping flag and existing opening cleanup. Bypass the reaction and dialogue, preserve carry = 1, dress("patty"), cinema(false), and let the story loop advance and save once. The proof only emits the skip flag. Neither the production cut nor the Patty destination was exercised here.
