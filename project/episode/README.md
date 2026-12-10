# Slop Wars: We Come in Peace (Probably)

The Honest AI Jam episode. A turn-based morning at 3i’d Fox Studios: four foxes, one filing
cabinet, three incidents, no hit points. This folder is the whole episode; the earlier prototype
(`studio.gd`, `desk.gd` and friends) is left as it was and still passes its own tests.

## Running order

| Beat | What happens | Where |
| --- | --- | --- |
| 1 | The printer prints "WE COME IN PEACE. (PROBABLY.)" and the cabinet blows open | `episode.gd` `opening()` |
| 2 | The gray patties: scan, brief, glint, sear, verify. Eight turns | `rules.gd` "patty" |
| 3 | The rejected-assets drawer produces the Drift Hydra. "It's us." | `belch()` |
| 4 | The studio budget runs out; Claude goes gray for three turns, until payday | `outage()`, `rules.gd` `_drift_clock` |
| 5 | He comes back as Fable. "Apparently I have an upgrade." | `fable_returns()` |
| 6 | Scope Creep: a new ticket every turn; then all four foxes ship it together | `rules.gd` "scope", `finish()` |
| 7 | Cleanup, SHIPPED, the drawer, "Don't.", the QA label | `finish()`, `ending()` |

## The rules, in one paragraph

The team shares four **Context**. A job costs what its button says, and most jobs end the turn.
Every job is two taps (who, then what), Coffee included, so one stray tap never spends a turn.
Each incident has a turn **deadline** (8, 10 and 14); missing it is the only way to lose, and you
retry that incident from its start. When no line of play can still make the deadline the game
says so once and offers the retry there and then. Every wrong call adds a point of **chaos**, which stays on the
floor for the rest of the episode; every third point calls a "mess sync" that costs one Context.
Torque's **Scan** never costs a turn, and what it finds stays on screen: in the brief, and as a
green or red line on every job button it has something to say about ("Scan: yours", "Scan: needs
Vig", "MUST SHIP", "NOBODY ASKED"), including Scope Creep tickets that print later. A plain fix on a Hydra head wears off if Torque does not verify it in time;
Fable's diagnostic sweep fixes a head so that it holds, and payday brings two Context back with
him. Blitzo's tape costs a turn but no Context. Claude's outage counts only actions that
take a turn, so scanning, a Verify with nothing to verify against, the menu, and closing the game
do not run it down.

## Files

- `rules.gd`: the three incidents as pure state (no nodes, no clock, no dice). Saves with `to_dict()`.
- `stage.gd`: the office, the cast on the `fox_walk` crew, cabinet, patties, Hydra, Creep, cameras.
- `acting.gd`: gestures and faces layered over the walk clips.
- `wardrobe.gd`: the shoulder patches, the Fable suit, the Hydra's off-model heads.
- `hud.gd`: every button and readout; redraws itself for landscape or portrait.
- `episode.gd`: who says what, when; saving; retry.
- `kit.gd`: small helpers for boxes, signs and pictures.

Saves go to `user://episode_v1.cfg`. The prototype's save files and keys are not read or written,
except that a first run honours the old "reduce motion" setting.

## Checks

From `project/`:

```
tools/episode_checks.sh
```

It runs the rules tests headless, then eight touch runs (`win`, `lose`, `lose_drift`, `lose_scope`,
`resume` and `menu` at 844x390; `win` and `lose` at 390x844), and ends with `EPISODE CHECKS PASS` or `EPISODE CHECKS FAIL`. A run
counts only if it prints its own PASS line and the engine logged no script error on the way.
Set `EPISODE_LOGS` to keep the logs, `EPISODE_RUNS` to choose runs. One run on its own:

```
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tests/episode_touch_run.gd -- win [folder for screenshots]
```

The touch runs tap the real buttons where they are on screen and use their own save file. `win`
plays the shortest winning line; it measures animation time only, not a person reading. `menu`
leaves for the title screen in the middle of a timed pause and restarts an incident. The lose runs
run the clock out in one incident each and retry it; `lose_scope` takes the "retry now" offer
instead. `win` also taps a fox twice in a row once, and the second tap must not start a job. Every frame,
all runs check that button titles fit their buttons and that no text is taller than its box.

## Where everything on screen comes from (for the jam logbook)

| Thing | Source |
| --- | --- |
| Vig, Blitzo, Torque, Claude | The studio's approved cast models in `cast/` (as in the prototype) |
| Fable | Claude's own model, recoloured and dressed in code (`wardrobe.gd`). The separate Fable master on the studio drive was not used: it was too large to fetch into this build |
| Drift Hydra | Built in code: copies of three cast heads, deliberately redrawn wrong, on necks of coloured boxes. Its emblem (`art/drift_emblem.png`) is a deliberately wrong logo drawn for this episode, and appears nowhere else |
| Scope Creep | The office printer model from `models/` plus paper arms and ticket cards built in code |
| Office, desks, cabinet | The office kit models in `models/` (as in the prototype) |
| Studio logo | `art/splash_logo.png`, the studio's splash art, unaltered |
| Fonts | DejaVu, Lato, GNU FreeFont (notices in `/notices`) |
| Sound and music | Synthesised from arithmetic by `tools/make_episode_audio.py`. No samples, no recordings, no voices |
| Words, rules, staging, code | Written for this episode with AI assistance, directed and accepted by the studio owner |

Engine: Godot 4.7.2, Compatibility renderer, GDScript only.

## Known gaps

Three independent reviews (fresh reviewers, not the builder) scored this episode about 6.5, 7 and
7.3 out of 10 against a gate of 8.5. None found a blocker in the last two. What keeps it under:

- **Length.** About 9 to 13 minutes in all for a first play, 5 to 7 of them inside the three
  incidents. The brief asks 20 to 30 and 10 to 15. Estimated, not timed with a person.
- **Depth.** After a scan, tapping the green option wins most games. Root cause decides Scope
  Creep; Fable's sweep and Vig's freeze are in no shortest line; the coach names the move.
- **Touch.** Jobs appear where the fox buttons were. A second tap within 220 ms is ignored, and
  Coffee is two taps, but a slow double tap (about 300 ms) on a fox still lands on a job.
- **Dead ends.** The exact "can this still be won" search is too slow to run every turn, so before
  the last three turns the game only catches dead ends it can count. In Scope Creep a hopeless
  position is usually announced only at three turns left.
- **Staging.** The battle line-up is bunched; portrait shows the stage in the top third of the
  screen; the outage close-up hides Claude's face behind his arm.
- **Finisher.** One right order (close, find, fix, prove) in four fixed slots; a fox tapped out of
  turn says why. Nothing from the incidents feeds into it and it cannot fail.
- The turn count on the SHIPPED card includes retried attempts, and says so.
- "Larger text" can still overflow the two longest Scope Creep ticket titles (not re-checked).
- `project.godot` still carries the prototype's name ("The Slop Wars - Proof Kitchen", which is
  also the web page title) and its portrait orientation lock. Both were left alone: the name is
  what the save folder is derived from.
- Not checked on a real phone, and the sound has not been judged by ear.
- Whether the cast models may be distributed publicly was still an open question in the earlier
  disclosure (`/prior-build-disclosure.md`); this episode does not change that.
- No independent playtest by a person has passed this episode yet. The builder's runs are not that.
