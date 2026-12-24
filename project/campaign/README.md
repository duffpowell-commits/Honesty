# Total Foxup: the campaign

The full game after the prologue episode (`episode/`, PR #16's round-1 build, kept as the intro). The
prologue's title card has a "The campaign" button, and its end card has "Begin the campaign". The
campaign's own title has "Prologue: the morning" to go back.

Placeholders first: Vig, Blitzo, Torque and Claude are the hand-built models in `cast/hand/` (the approved
designs on the approved skeletons; Draper stands on the
cast rig in a scarf until his model lands). The enemies are built in code out of the studio's own things
(`foes/README.md`). Music: Vig's theme and office loop, plus two
synthesized placeholder loops for battles and bosses (`tools/make_placeholder_music.py`). The art pass
replaces placeholders file by file; nothing in the rules depends on a model.

## Shape

| Part | What happens | Where |
| --- | --- | --- |
| Cold open | The Full Automation's letter, Draper walks in, pick a lead, give out roles, a first fight | `story.gd` CAMP_INTRO, `campaign.gd` |
| Arcs 1 to 5 | One villain pair each: the Approvers, the Narrators, the Optimizers, the Rewriters, the Closers. They cut the crew's hooks on the way in | `data.gd` ARCS, `story.gd` ARC |
| A field | Four floors of a branching map: fights, a hook to win back per floor, safe rooms, caches, events. Floor 3 ends at a mid-boss (False Green, the Drift Hydra, Scope Creep, the Rebase Wyrm, Fable Unsupervised), floor 4 at the pair | `state.gd` FLOORS, `campaign.gd` field |
| Studio days | Three days of two slots between arcs: hang out in pairs (bonds), train, upgrade the studio, shop, spar, crunch (money now, tired later) or rest | `data.gd` ACTIVITY, `campaign.gd` days |
| Finale | The loop opens; credits | `story.gd` FINALE |

## Places

Every fight is in the studio, whichever arc the crew is in (Duff, Dec 21); story scenes and the field map are
in the arc's own place. In an arc's fight its colour shows in the studio's big window and nowhere else. What
stands where, and why it belongs to which fox: `sets/README.md`. `arena.gd` `go_studio()` / `go_arc()`.

## The fight

- Weakness chart: Build, Break, Review, Test, Ship. A weak hit or a crit knocks a target down; knocking
  down a standing target gives ONE MORE. Bosses take 3 weak hits to go down.
- BATON PASS hands a One More to another front-line fox (each pass in a chain hits harder), or to the
  Harness, who swaps in and takes the passer's role and kit. The swap stays after the fight.
- Every enemy down plus a One More: SHIP IT, the all-out attack.
- Roles: Orchestrator, Builder, Reviewer, Playtester on the front line, Harness on the bench. Each role
  adds skills and boosts one type. Only the Reviewer scans (free, once a turn). The Harness feeds the
  front line SP every round and runs the hooks (lint: weaknesses show after a hit; guard: a fox holds at
  1 HP once; budget: more SP). Villains cut hooks in the fight too.
- Dual techs: ten, one per pair, unlocked at bond rank 2, 40% stronger at rank 5.
- Difficulty: Safe Mode, Normal, Crunch. After any loss: retry, change the lineup, or drop to Safe Mode.
  Before every boss the game names who would be safest on the bench.


**On a turn the screen holds only what the turn needs** (Vig, Dec 22: "a crowded interface"; it had 41 bits of text
up, now 12): the name, HP and SP of whoever is up, a face and a health bar for the rest, each enemy's name and health,
and a weak spot once somebody has found it. ATTACK and SKILL are big; SCAN, ITEM, GUARD and DUAL are small. INFO holds
everything else: the whole weakness chart, roles, SP, the Harness and the hooks. `tests/campaign_fight_screen.gd`
counts.

## Checks

```
godot --headless --path project --script res://tests/campaign_rules_tests.gd    # CAMPAIGN RULES PASS
godot --headless --path project --script res://tests/campaign_sim.gd           # CAMPAIGN SIM PASS
godot --headless --path project --script res://tests/campaign_autoplay.gd -- vig 10   # CAMPAIGN AUTOPLAY PASS (vig)
godot --headless --path project --script res://tests/campaign_dialogue_fit.gd     # CAMPAIGN DIALOGUE FIT PASS
xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 390x844 \
  --script res://tests/campaign_shots.gd -- /tmp/shots 60 1.0 1.0 1.2 [field|days]  # screenshots, not a test
```

- `tests/campaign_fight_route.gd`: lose, change the lineup, lose, retry, win, back on the map; a second fight;
  the boss, the outro, the days and the second arc, with the first arc's place gone. Real screens, autoplay off.
- `tests/campaign_ring.gd`: the four corners. With a window (390x844, 844x390): no fox stands in front of an enemy in
  any fight shot, and the fox whose turn it is shows whole, clear of the commands. Headless with `--fixed-fps 60`: every
  attack lands beside its target on the attacker's side and goes home, and swaps go round the outside.
  `tests/campaign_fight_clip.gd` records a fight.
- The first fight teaches three ideas, each the first time it can be used and each with its reason (`battle_core.gd`
  `_teach`, `battle_view.gd` `_tip_words`): hit what an enemy hates and it falls over, so you go again (One More); hand
  that go to a fox who has what the other one hates (BATON PASS); with everyone down nobody can hit back (SHIP IT). When the lead can't reach that fox
  (the only one is on the Harness) the tips set the enemy up with Repro instead, for a sure knock-down (`teach_step`). The
  crew acts first and each enemy survives the first weakness hit it takes. Through the first arc a line under the chart
  says what its marks mean. `tests/campaign_first_fight.gd` checks the rules headless and the screens with xvfb-run.
- `tests/campaign_turn_pick.gd` (needs xvfb-run): turns the phone in the middle of picking a target, then taps an enemy.
- `tests/campaign_target_taps.gd` (needs xvfb-run): at 390x844 and 844x390, for every line-up, a real tap on an
  enemy's button picks that enemy, buttons don't overlap and whole names show.
- `tests/campaign_foes.gd` (headless): every enemy has its model, its six clips, its feet on the floor and its place in the
  budgets, and does what the arena asks. `tools/look_enemies.gd` takes pictures of them.
- `tests/campaign_places.gd`: every fight in the first field is in the studio and the crew goes back after; no
  prop stands on the fight's floor; triangle and mesh budgets. `tests/campaign_stills.gd`: fixed pictures of
  12 fights and every place. `tools/perf_places.gd`: how long places take to load. `tools/perf_campaign.gd`: triangles, draw calls and memory (needs xvfb-run).
- `tools/wide_checks.sh` (needs xvfb-run): the title and the campaign's screens at 390x844, 844x390
  and 1920x1080, every button on screen and at least 48 px sideways, no two overlapping, and the phone
  turned on every screen (`tests/campaign_layout.gd`, `tests/title_layout.gd`). CI job `screens`.
- `campaign_sim.gd` plays the whole campaign on the rules for every lead: a player who reads the chart
  finishes Normal with 0 to 4 losses and never more than 3 retries on one fight; a player who only presses
  Attack is stopped in arc 1; Safe Mode finishes without a loss.
- `campaign_autoplay.gd` plays the real screens start to credits (about 5 minutes at 10x).
- The CI workflow `.github/workflows/slop-wars-campaign.yml` runs all three, then exports the signed APK.

## Not done yet (honest list)

- Length: the autoplayer gets through 88 fights in about 55 minutes of game time at 1x. A person reading,
  choosing and exploring will take longer, but the 15 to 20 hour target needs the deepening pass (more
  floors and fights, more events and bond scenes). Nobody has timed a human play.
- Faces (Duff, Dec 18, "Both"): expression portraits now, 3D face rigging in the deepening pass. A
  line's mood picks `portraits/<id>_<mood>.png` (angry, worried, smug, happy) and falls back to the
  neutral painting, so the sixteen paintings can land one file at a time. The approved rigs have no face
  bones or blend shapes (Vig: third-eye blink only), so 3D faces need rigging work on all four rigs;
  that overlaps the fox LOD/skeleton lane (PR #20) and waits for it.
- Art: Draper on a stand-in rig, no walk clips (moves are tweened), no
  voice. Battle and boss music are synthesized placeholders.
- Writing: draft by Claude, for Torque or Blitzo to review.
- Wide screens (Duff, Dec 19: "wide everywhere", the APK turns too): every campaign screen has an
  upright and a sideways layout, sideways screens use a 900x500 canvas so a 64-unit button is 50 px at
  844x390, the camera keeps a 16:9 picture's height when sideways (`arena.gd` `_fit_camera`), and
  turning the phone redraws the screen being shown. Checked by `tools/wide_checks.sh`. Not checked on a
  real phone yet.
