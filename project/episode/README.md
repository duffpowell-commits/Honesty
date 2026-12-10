# Slop Wars: We Come in Peace (Probably)

The Honest AI Jam episode. A turn-based morning at 3i’d Fox Studios: four foxes, one filing
cabinet, five incidents, no hit points. This folder is the whole episode; the earlier prototype
(`studio.gd`, `desk.gd` and friends) is left as it was and still passes its own tests.

## Running order

Each incident is caused by the way the one before it was closed.

| Beat | What happens | Where |
| --- | --- | --- |
| 1 | Claude's one-line printer fix "passed". The printer prints "WE COME IN PEACE. (PROBABLY.)" and the cabinet blows open | `episode.gd` `opening()` |
| 2 | **Incident 1, the gray patties**: scan, brief, glint, sear, verify. Eight turns | `rules.gd` "patty" |
| 3 | Claude re-runs the build board "to be safe". Everything passes in 0.0 seconds | `greenlight()` |
| 4 | **Incident 2, False Green**: read the evidence, break the passes that tested nothing, fix them, and have Torque re-run them. Stamping a light PASSED is always wrong. Nine turns | `rules.gd` "green" |
| 5 | The three fakes get filed in the rejected-assets drawer, which produces the Drift Hydra. "It's us." | `belch()` |
| 6 | **Incident 3, Drift Hydra.** The studio budget runs out; Claude goes gray for three turns, until payday | `rules.gd` "drift", `outage()` |
| 7 | He comes back as Fable. "Apparently I have an upgrade." | `fable_returns()` |
| 8 | Everything that was told "after lunch" during the outage crawls out of the drawer | `pileup()` |
| 9 | **Incident 4, Backlog Wave**: three waves (two, three, four). Ticks duplicate, the Leech drinks Context, the Brute makes a mess; Torque signs each wave off. Sixteen turns | `rules.gd` "backlog" |
| 10 | The closed tickets went to the printer, which has read them and printed a roadmap | `creep_rises()` |
| 11 | **Final incident, Scope Creep**: a new ticket every turn; then all four foxes ship it together | `rules.gd` "scope", `finish()` |
| 12 | Cleanup, SHIPPED, the drawer, "Don't.", the QA label | `finish()`, `ending()` |

## The rules, in one paragraph

The team shares four **Context**. A job costs what its button says, and most jobs end the turn.
Every job is two taps (who, then what), Coffee included, so one stray tap never spends a turn.
Each incident has a turn **deadline** (8, 9, 10, 16 and 14); missing it is the only way to lose, and you
retry that incident from its start. When no line of play can still make the deadline the game
says so once and offers the retry there and then. Every wrong call adds a point of **chaos**, which stays on the
floor for the rest of the episode; every third point calls a "mess sync" that costs one Context.
Torque's **Scan** never costs a turn, and what it finds stays on screen: in the brief, and as a
green or red line on every job button it has something to say about ("Scan: yours", "Scan: needs
Vig", "MUST SHIP", "NOBODY ASKED"), including Scope Creep tickets that print later. In False Green
the scan gives no verdict, only what each check actually did, in gold ("0 checks ran", "Matched
itself"); deciding which passes are fake is the player's job. In the Backlog Wave the scan costs one
Context and says which fox each kind needs: anyone closes a Tick, only Vig cuts the Leech's thread,
only Claude (or Fable's sweep, in one go) takes the Brute down, and Blitzo's root cause clears
every Tick at once. A cleared wave pays two Context when Torque signs it. A plain fix on a Hydra head wears off if Torque does not verify it in time;
Fable's diagnostic sweep fixes a head so that it holds, and payday brings two Context back with
him. Blitzo's tape costs a turn but no Context. Claude's outage counts only actions that
take a turn, so scanning, a Verify with nothing to verify against, the menu, and closing the game
do not run it down.

The **coach line** under the brief tells the player what to tap only in the patty tutorial. In the
four later incidents it says how things stand and names no fox and no job, until a call goes wrong
in that incident; from then on it says what to do, as it did before.

The **release** at the end is the four foxes committing in the one order that works (close, find,
fix, prove). It can go wrong: Torque counts the incidents that were closed without a wrong call,
and every second one buys one more wrong call in the release (one to three in all). One more
than that and the Creep gets a page out: RELEASE SLIPPED, and the release starts again. Each fox's
line as it commits depends on how its own incident went (Vig: Scope Creep, Blitzo: the backlog,
Fable: the Hydra), and Torque's on whether the false green was shipped. Each incident's wrong calls
and that one choice are kept in the save; a save without them counts every incident as not clean.

## Files

- `rules.gd`: the five incidents as pure state (no nodes, no clock, no dice). Saves with `to_dict()`;
  a save made mid-incident by the three-incident build still loads.
- `stage.gd`: the office, the cast on the `fox_walk` crew, cabinet, patties, build board, Hydra,
  the IN tray and the backlog mobs, Creep, cameras.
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

It runs the rules tests headless, a malformed-save check, then thirteen touch runs (`win`, `lose`, `lose_green`, `lose_drift`,
`lose_backlog`, `lose_scope`, `resume`, `resume_backlog`, `menu` and `slip` at 844x390; `win`, `lose` and `slip` at
390x844), and ends with `EPISODE CHECKS PASS` or `EPISODE CHECKS FAIL`. A run
counts only if it prints its own PASS line and the engine logged no script error on the way.
Set `EPISODE_LOGS` to keep the logs, `EPISODE_RUNS` to choose runs, `EPISODE_JOBS=3` to run three
touch runs side by side (the whole set is slow one at a time). One run on its own:

```
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tests/episode_touch_run.gd -- win [folder for screenshots]
```

The touch runs tap the real buttons where they are on screen and use their own save file. `win`
plays the shortest winning line; it measures animation time only, not a person reading. `menu`
leaves for the title screen in the middle of a timed pause and restarts an incident. The lose runs
run the clock out in one incident each and retry it; `lose_scope` takes the "retry now" offer
instead. `resume_backlog` leaves in the second wave and comes back through Continue. Every turn,
all runs check that the room shows this incident's trouble and no other (board, Hydra, mobs: as
many on the floor as the rules say), and a run that reaches the end must have closed the five
incidents in order and met three waves of two, three and four. Every turn after the tutorial, all
runs check that the coach names no move while the incident has no wrong call, and does once it has
one. `slip` starts from a save at the release after a morning with a wrong call in every incident:
two calls out of turn must slip the release, the retry must come back to it, and one more wrong
call there must not slip it again. `win` also taps a fox twice in a row once, and the second tap must not start a job. Every frame,
all runs check that button titles fit their buttons and that no text is taller than its box.

## Where everything on screen comes from (for the jam logbook)

| Thing | Source |
| --- | --- |
| Vig, Blitzo, Torque, Claude | The studio's approved cast models in `cast/` (as in the prototype) |
| Fable | Claude's own model, recoloured and dressed in code (`wardrobe.gd`). The separate Fable master on the studio drive was not used: it was too large to fetch into this build |
| Drift Hydra | Built in code: copies of three cast heads, deliberately redrawn wrong, on necks of coloured boxes. Its emblem (`art/drift_emblem.png`) is a deliberately wrong logo drawn for this episode, and appears nowhere else |
| Scope Creep | The office printer model from `models/` plus paper arms and ticket cards built in code |
| Build board (False Green) | Built in code: a board on legs, four lamps, lettering in the fonts below |
| Ticket Tick, Context Leech, Backlog Brute | `episode/mobs/ticket_tick.glb`, `context_leech.glb`, `backlog_brute.glb`: the art lead's reduced copies (15,000, 15,000 and 29,999 triangles, 768 px textures, no rig, no animation) of the studio's approved Ticket Tick B, Context Leech C and Backlog Brute B models, unaltered as delivered on 2026-12-10 (SHA-256 `e6b6cff5...b77c`, `e6d41d5b...921b`, `f29f1d12...904b`). They hop, sway and squash in code. **Delivered for QA, not yet cleared**: art, rig and phone checks were still pending when they went in. If a file is missing, `stage.gd` builds a paper stand-in instead (`_stand_in()`) |
| IN tray | Built in code |
| Office, desks, cabinet | The office kit models in `models/` (as in the prototype) |
| Studio logo | `art/splash_logo.png`, the studio's splash art, unaltered |
| Fonts | DejaVu, Lato, GNU FreeFont (notices in `/notices`) |
| Sound and music | Synthesised from arithmetic by `tools/make_episode_audio.py`. No samples, no recordings, no voices |
| Words, rules, staging, code | Written for this episode with AI assistance, directed and accepted by the studio owner |

Engine: Godot 4.7.2, Compatibility renderer, GDScript only.

## Known gaps

This five-incident version has **not** been independently reviewed or played by a person. The
three-incident version before it (`b7ddb74`) was scored about 6.5, 7 and 7.3 out of 10 by fresh
reviewers on its earlier commits, against a gate of 8.5; length and depth were what kept it under.
What is known to be short of the brief here:

- **Length is an estimate, not a timing.** The best line of play is 127 lines and 1,425 words in
  the talk strip (767 of them inside the incidents), 36 turns and 170 taps, with five to six
  minutes of animation; button labels, briefs and hints are read on top of that. Reading at a
  phone pace (150 to 200 words a minute), choosing with some care, and taking more turns than the
  best line does, a first play should come to roughly 16 to 22 minutes, 11 to 15 of them inside
  the five incidents. The brief asks 20 to 30 and 15 to 18, so this is at or just under the
  bottom of it. Someone who taps through without reading will finish in about 10. Nobody has
  timed a person; that timing, not this sum, is what should decide whether more play is needed.
- **The backlog mob models are in for QA, not cleared.** They are the art lead's reduced copies of
  the approved models, used as delivered. They have no rig: all movement is code moving the whole
  model. The Brute cannot lose layers, so a "3 LAYERS" sign over it counts down instead. With four
  Ticks, the Leech and the Brute on screen they add about 105,000 triangles; that has not been
  measured on a phone. They add about 10 MB to the download (28 MB zipped in all, from 18). The same commit without the three
  files (`7012161`) falls back to code-built stand-ins.
- **The Hydra has three heads**, not the five the creative lock asks for, and the build board is
  code-built: the five-head Hydra and the False Green art were not reachable from the build session.
- **Backlog Wave rules are the builder's reading** of "escalating, using existing enemies, choices
  and multi-target moves": the jobs are the existing ones (park, stamp, build, root cause, sweep,
  scan, verify); what each mob does each turn (duplicate, drink one Context, drop a mess) is new
  and has not been approved line by line.
- **Depth.** False Green has no "tap the green option" line: the scan gives evidence, not answers.
  Elsewhere a scan still names the right fox. Vig's freeze is in no shortest line. After the
  tutorial the coach names a move only once a call has gone wrong in that incident; whether that
  is the right amount of help for a first-time player has not been tried on a person.
- **Touch.** Jobs appear where the fox buttons were. A second tap within 350 ms is ignored (it was
  220), and Coffee is two taps; a slower second tap on a fox still lands on a job.
- **Dead ends.** The exact "can this still be won" search is too slow to run every turn, so before
  the last three turns the game only catches dead ends it can count. In Scope Creep and the
  Backlog Wave a hopeless position is usually announced late.
- **Staging.** The battle line-up is bunched; portrait shows the stage in the top third of the
  screen, where the Ticks are very small; the outage close-up hides Claude's face behind his arm.
  In landscape the talk strip covers the floor in front of the foxes, which is why the small mobs
  stand in a tray.
- **Finisher.** One right order (close, find, fix, prove) in four fixed slots; a fox tapped out of
  turn says why. It can now slip and be retried, and the wrong calls it allows and four of its
  lines come from how the incidents went. That is the builder's reading of "decisions earned in
  earlier encounters inform the finale"; it has not been approved line by line. It is still one
  short puzzle with the same answer every time, not a fifth battle, and the choreography is the
  four existing gestures in turn, not a new synchronized sequence.
- The turn count on the SHIPPED card includes retried attempts, and says so.
- "Larger text" can still overflow the two longest Scope Creep ticket titles (not re-checked), and
  has not been looked at in the two new incidents.
- A run saved by the three-incident build during its "belch" or "creep" scene resumes into this
  build's version of that scene, which now refers to an incident that save never played.
- `project.godot` still carries the prototype's name ("The Slop Wars - Proof Kitchen", which is
  also the web page title) and its portrait orientation lock. Both were left alone: the name is
  what the save folder is derived from.
- Not checked on a real phone, and the sound has not been judged by ear.
- Whether the cast models may be distributed publicly was still an open question in the earlier
  disclosure (`/prior-build-disclosure.md`); this episode does not change that.
- No independent playtest by a person has passed this episode yet. The builder's runs are not that.
