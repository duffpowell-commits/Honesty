# Slop Wars episode: builder handoff

Written by the builder lane so a fresh session can pick up without the chat
history. Facts only; nothing here is a review verdict.

## Checkpoint 2026-12-10 18:15 UTC

### Where things are

| What | Where | State |
|---|---|---|
| This session's branch | `duff/brave-archimedes-tvpjyi`, draft PR #4 | `b7ddb74` plus this note only |
| Frozen candidate | `review/slop-wars-episode-b7ddb74` @ `78c1a3f` | three encounters; ZIP 17,855,797 bytes, SHA-256 `d19a9c7083e55be60b77c813a4736109d80be1e7a139ffea57b4032c05466c0c` |
| Fallback 1 | `review/slop-wars-freeverify-0b697c5` @ `d100011` | untouched |
| Fallback 2 | `review/slop-wars-round2-54f40c4` @ `30dfb8c` | untouched |

Do not push to any `review/*` branch, post to the Nexus board, merge or
submit to the jam without Duff's yes for that exact action.

### Reviews so far (fresh sub-reviewers, not Torque, not acceptance)

- `a11ae27` about 6.5, `7f3df61` about 7, `a27a8dd` about 7.3. Gate is 8.5.
- `b7ddb74` has not been independently reviewed or played by Torque.
- Still open from the third review: jobs appear under the fox buttons (a
  300 ms double tap can land on one), Scope dead ends are called late,
  portrait cinematics use the top third, battle line-up is bunched, the
  finisher cannot fail and is not fed by the run, sweep and freeze are
  dominated, the explosion needs a real shot, larger-text titles, a typed
  save value such as `chapter=42` throws a script error.

### Current assignment (Duff, 2026-12-10 17:16 UTC)

Five encounters: Gray Patty, False Green, Drift Hydra, Backlog Wave, Scope
Creep. Keep the RPG rules, the three-turn outage, the Fable return, the
earned finale and the cleanup. 15 to 18 minutes of play, 20 to 30 total, no
padding. Freeze the next playable candidate with commit, ZIP size and
SHA-256; Duet routes it to Torque. Friday night (Dec 11) is the freeze
target on the board; the jam closes Sun Dec 13 19:00 UTC.

### What the Creative Lock and the board say (read 17:20 UTC)

- Lock block 16:25: False Green sits after Patty and teaches "deceptive QA
  success, accurate evidence/Verify". Backlog Wave sits after the Hydra and
  before Scope Creep and is "escalating ... using existing
  enemies/choices/multi-target transitions". Nothing else is specified for
  either: no turn counts, lines or key fox.
- Lock block 16:41: Ticket Tick B, Context Leech C and Backlog Brute B are
  an "art-only substitution for approved existing wave roles, not
  independent new mechanics or scope", with "visual rig/provenance/rights/
  device QA before integration". Two eyes only.
- Lock block 14:40: the Hydra should have five mismatched fox heads (Vig,
  Torque, Blitzo, Claude, Draper). `b7ddb74` has three. The five-head
  archive was not reachable (403) when Vig wrote that.
- Lock: the Scope Creep master is the Dec 7 GLB (79,993,120 bytes); the
  printer in the build is called a placeholder.
- Outage: "three turns count only when actual turns advance".
- Board 16:25 (Vig, owner decision): "asset-first recovery, no new spend or
  placeholders"; "Duff alone chooses final jam build/submission".
- No task ID or lease exists for this lane. It is tracked by branch and SHA.

### Assets (private library, read access checked 17:25 UTC)

Folder metadata and the manifest open from this session. Masters are far
too heavy for a web build (Tick 1.75M triangles and 63 MB, Leech 1.16M and
42 MB, Brute 4.33M and 147 MB). Vig's lower-poly candidates are one ZIP,
42,234,797 bytes, SHA-256 `dc2e8173...6aa9e` (15k, 15k and 30k triangles,
no rigs, no animation), marked by Vig as not yet accepted. The builder does
not regenerate, decimate or re-texture any of these.

**Blocker, reported 17:35 UTC:** the Drive connector refuses any file over
10 MB ("This file is over Google's 10 MB limit for downloads through this
connector"). The candidates ZIP and all three masters are over it, so no
mob bytes can reach a cloud build session this way. Unblock: each cleared
mob as its own GLB under 10 MB in the same folder (1 to 3 MB with 1024 px
textures suits the phone build; the whole game pack is 7.8 MB today).

### Handover, 2026-12-10 18:15 UTC

Duff moved the five-encounter assignment to a new production session. This
session stops here. Head of this branch is this note on top of `b7ddb74`;
the game code is byte-for-byte `b7ddb74`. Nothing is unpushed. Nothing went
to a review branch or the board after the 16:18 UTC freeze entry.

**Built for False Green and Backlog Wave: no code.** No rules, tests, story,
HUD or stage lines were written for either. What exists is the design below
and the notes on where it plugs in. It is one builder's proposal: not
reviewed, not played, not approved.

### Proposed design: False Green (`green`, after Patty)

The printer reports four passes. One test actually ran. The three fakes are
the three things that come back as the Hydra's heads, so the fox for each
matches the Hydra: logo is Vig, SAVE button is Claude, "all tests pass" is
Blitzo. A fourth check (patty labels, signed in incident 1) is real.

- Opens on a fake win card ("PROOF ACCEPTED", Ship it / Torque, look at
  this). Shipping bounces: one chaos, and the Lock's lines "Technically, it
  passed." / "So would a rock."
- Torque: `evidence` on one check, 1 Context, no turn. Shows whether it is
  real and who it needs. `verify`, 1 Context and a turn, signs only checks
  with evidence (a real one that was looked at, or a fake that was fixed).
  With no evidence anywhere it is the free lesson, as in Patty.
- Vig `pin`, Blitzo `stamp`, Claude `rewire` on a check: 1 Context, a turn.
  Right fox on a fake fixes it. Wrong fox, or "fixing" the real one, is a
  mistake and one chaos. Same ids as the Hydra so the poses carry over.
- Win: all four signed. The real check still needs evidence before Torque
  signs it: true is not enough, evidenced is. Deadline 8 turns.
- By hand: looking at everything first is 6 turns, the shortest line is 5.
- Lower bound for `hopeless()`: turns = fakes unfixed + 1 verify, plus
  coffee for (fixes + verify + unseen real checks) Context.

### Proposed design: Backlog Wave (`wave`, after the Hydra, Fable in)

Three waves, one deadline. Each kind has one fox, the same split as the
rest of the game: Ticket Tick is Blitzo (it is a bug), Context Leech is Vig,
Backlog Brute is Fable. This fits the Lock's "art-only substitution": the
three models are skins on three roles.

- Waves: Tick + Leech; then Tick, Tick, Leech; then Tick, Tick, Leech and a
  two-layer Brute.
- Singles, 1 Context and a turn, aimed at a kind, not an individual (keeps
  each fox to four buttons): Blitzo squashes a Tick, Vig pulls a Leech,
  Fable breaks one layer off the Brute and a Tick drops out of it. Wrong fox
  is a mistake and one chaos.
- Multi-target, 2 Context and a turn: Blitzo's root cause closes every
  Tick, Vig closes every Leech, Fable's sweep finishes the Brute with no
  dropped Ticks.
- While any Leech is live at the end of a turn the team loses 1 Context
  (at most 1 a turn, never below 0, so coffee always nets something).
- Torque: `scan`, 1 Context, no turn, stays on and puts "Scan: yours /
  needs X" on the buttons. `verify`, 1 Context and a turn, only when
  nothing is live: signs the wave, refills Context, next wave walks in at
  the end of that turn (no Leech drain on the turn it arrives).
- By hand: best line about 11 turns with one coffee; Leech-first with
  singles only about 17. Proposed deadline 18. These need the scripted-line
  tests before they count. A full search is too big for this one: test
  with fixed lines, and give `hopeless()` a job count only.

### Where it plugs in (read from `b7ddb74`)

- `episode.gd` saves the chapter by name and checks it against `ORDER`, so
  adding chapters keeps old saves. But `dress()` and the Fable flag in
  `battle()` use positions in `ORDER` (`n >= 4`, `n <= 6`): switch those
  to names first.
- `rules.gd` `from_dict()` rejects a save that lacks any field in
  `FIELDS`. New fields must be optional there, or a `b7ddb74` save taken
  mid-incident stops loading.
- `rules.gd`: add to `DEADLINES`, `actions()`, `act()`, `_end_turn()`,
  `objective()`, `cue()`, `_least_turns()`, `win_line()`, `lose_line()`,
  the coffee line table and `start()` messages.
- `episode.gd`: `TITLES`, `OPENERS`, `MOVES`, `coach()`, `target_point()`,
  `show_rules()`, new events in `play()`. `hud.gd`: `CHAPTERS`, the brief
  panel. `stage.gd`: one sync function per encounter, like `sync_hydra`.
- Tests: `tests/episode_rules_tests.gd` (write the new checks first and see
  them fail), then `tests/episode_touch_run.gd` modes and
  `tools/episode_checks.sh` runs for the two new incidents.

### Suggested order

1. Rules and rules tests for `green`, then `wave`.
2. Story, HUD and stage for both, with touch runs for win and lose.
3. Mob models only once bytes are deliverable and Vig has cleared them.
4. Full check set, web export, freeze check, fresh reviewer, corrections.
5. Freeze: commit, ZIP size, SHA-256. Ask Duff before any review-branch
   push or board post.

### How to run the checks

See `README.md` in this folder. Short form, from `project/`:

    tools/episode_checks.sh          # last line EPISODE CHECKS PASS
    godot --headless --path . --export-release "Web" <dir>/index.html
