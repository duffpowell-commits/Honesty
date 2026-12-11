# Frozen Sonnet web input regression

Run against an already extracted, authorized copy of the Godot 4.8 export from game commit `00814daa6ccd93bfd8c6b722d5f4b426adaaca8b`. The runner verifies all seven members against `runtime.sha256` before starting the loopback server. Dependencies are Python 3, Pillow, Playwright for Python and Chromium. Use an empty private evidence directory.

```sh
python tools/browser_tests/visible_touch.py /path/to/extracted-export /path/to/evidence
```

Use `--chromium PATH` to select Chromium and `--width 780` for a single case. The reference captures use Chromium 156.0.8078.79, SwiftShader, device scale factor 1, and normal text. Each width starts in a fresh browser context. Reload in the long case uses that context's own browser storage.

The case table identifies each intended HUD action and its visible result. Coordinates are CSS pixels measured on prior standalone screenshots. The runner waits for the specified rendered labels, taps each target once, records the browser's down/up coordinates, recipient and timestamps, and checks the following screen. A DOM canvas receipt cannot identify a Godot button. Separate outcome checks distinguish actions such as Save breaking, Back, and the free and paid Verify. Context is counted from the cyan pips. Turns are checked against a reference digit. The captured PNGs and JSONL traces include intermediate screens for inspection.

`labels.zip` contains small monochrome crops of the frozen game's UI captured in the earlier December 11 normal-input investigation. Each check in `cases.json` specifies the mask name and upper-left screenshot position. The test compares foreground overlap, ignoring the animated background outside these regions. Changed labels, fonts, scale or rendering can require a new reviewed baseline. Inspect the saved failure frame before revising an expectation.

At 390×844 and 844×390 the cases cover title, all four phone tabs, close, opening resume, Scan and the pre-brief Verify. The 780×360 case also checks paid Verify, Coffee, opening the six-entry Blitzo menu, Back, breaking Save, Back after reflow, closing Settings during an encounter and restoring the incident with Continue. It stops before another Studio logo test. These are developer browser checks. Torque's original launch-surface failure and physical phone acceptance are tracked separately.
