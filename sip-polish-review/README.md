# Quiet morning · motion comparison

[Portrait](quiet-morning-polish.mp4) · [Synchronized comparison](comparison.mp4) · [Editable project](../opening)

Approved left, polish right. The lower pair is a diagnostic side view only. Both silent takes run 256 frames at 30 fps (8.533 seconds), with taps injected at frames 51 and 230 in the standalone preview. The upper left uses the original portrait recording frames. Godot 4.8.stable.official.6b1d9928d rendered the new portrait and both side views at fixed steps. The dialogue still waits for input in live playback.

Source 9b7741568901782b9ee52e09c9ce55751995394e descends from af9ed967591b54bdf8520cffd796ba158700fc64. Only the scene motion script and its test changed. The old opening-review ZIP and its manifest belong to the original cut.

A 10.2 mm shoulder lead eases into the reach while the head stays fixed. The mug descends 1.97 mm then 0.17 mm in the final two steps before contact. Across 121 samples the jaw stayed closed during the sip and the held grip remained locked. Estimated held thumb and finger clearances to the grip stayed below 0.84 mm. This sampled geometry check cannot exclude all between-frame collisions. Normal completion and nine Skip timings returned the same 29-bone pose and planted mug with a single exit. Existing sleeve and forearm texture breaks remain visible. No new Web export, physical phone, independent review or gameplay test.

From the root verify SOURCE.sha256 with sha256sum -c sip-polish-review/SOURCE.sha256. From opening/ run
```
godot --headless --editor --import
godot --headless --script tests/verify.gd -- "$PWD/../paw/evidence/trace.txt"
```
Verify SHA256SUMS inside sip-polish-review/. Clip metadata in clip.txt is in alphabetical filename order.
