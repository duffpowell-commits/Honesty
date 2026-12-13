# T-057 opening shot log (Blitzo, animation contest)

Source: frozen build `acd24326e85ffd0f14a34b50505a78f687699b4e` (PR #11's T-057 reference), `project/episode/episode.gd`
`opening()` (lines 888-944), `battle()`, `stage.gd` SHOTS / `close_up()`, `acting.gd`. Walked in Godot 4.8.stable.official.6b1d9928d
(xvfb, opengl3, `--fixed-fps 30`, portrait 540x960, the project's own viewport) from the title's New game through the patty
incident's first tutorial prompt.

Timecodes are seconds from the New game tap. Every spoken line is tap-paced in the game (`say()` waits for a tap), so the times
below assume a 3.0 s read per line; only the 0.8 s, 0.9 s, 0.7 s, 1.1 s and 1.8 s pauses and the camera move lengths are fixed by
the build. Fox identity in shots is from stage positions (`stage.gd` marks), not name tags: Vig 0, Blitzo 1, Torque 2, Claude 3.

Rule applied: a dialogue shot that frames a fox at medium or closer needs acting timed to the line, including silent listeners in
frame. A reusable idle is acceptable in wide shots only. The build calls `close_up()` / `face_up()` nowhere in the opening (only
in the later outage and Fable scenes), so the tightest dialogue framings here are `desk_row`, `cabinet`, `cabinet_low` and `plate`.

What the build does on every line now (`episode.gd _speak` + `acting.gd`): the speaker gets `talk(len*0.035 s, 0.8-3.0)`, a jaw
flap of 9 +/- 8 degrees at 19 rad/s plus a 1.6 degree head nod; every other fox turns its head to the speaker. Vig's rig has no
jaw, so on Vig only the nod shows. Habits add a constant head bob on Blitzo (2.4 deg) and Claude (0.6 deg). "Printer:" lines
trigger nothing. No line has a voiceover.

| Shot | Time (s) | Camera | Cast in frame | Line or beat (original text) | Existing motion | Missing motion | Pri |
|---|---|---|---|---|---|---|---|
| S01 entrance | 0.00-0.87 | `office` wide, 7.0 s move to `desk_row` starts | all four, small | (beat) Vig's arrival; 0.8 s pause | Vig `step_turn_settle` (root moves, ends on `arrive_vig` about 6.9 s, then `idle_inplace`); Blitzo stamp_up/stamp_down/think; Torque think; Claude type | none needed (wide) | P2 |
| S02 first line | 0.87-~3.9 | camera still moving in | Vig mid-walk (front left), Torque, Claude; Blitzo at left edge | "Vig: Quiet morning. Nobody touch anything." | Vig nod only (no jaw), walking clip; others head-turn to Vig | Vig delivers it mid-walk with no mouth, eyes or brow (rig has none, see README); listeners only turn heads; nothing reacts to "Nobody touch anything", which the cabinet beat pays off | P1 (medium-wide, moving) |
| S03 first held dialogue two-shot | ~3.9-~6.9 move, held from 7.0 | `desk_row` (42 deg; wider in portrait) | Vig foreground (largest), Torque, Claude; **Blitzo, the speaker, sits at the left frame edge and is mostly cropped in portrait** (frames 00221, test clip 00243) | "Blitzo: No bugs since nine. I feel unwell." | Blitzo generic jaw flap + bob; Vig `idle_inplace` + head turn; Torque/Claude head turn | speaker framing in portrait; delivery specific to the line; listener reaction (Vig is the biggest face on screen and only turns his head) | **P0** (test shot) |
| S04 | ~6.9-~12.8 | `desk_row` | same | "Claude: Well, I fixed the printer driver. You know how it kept spitting out blank pages? That was one line." | Claude jaw flap capped at 3.0 s for a ~100-character line, then a still mouth while the line is still up; others head-turn | line-specific acting (pride, "one line"); listener reactions from Vig in the foreground | P1 |
| S05 | ~12.8-13.7 | 0.9 s move to `cabinet` | Claude by the printer | (beat) cabinet rattles 0.35, print sfx, everyone watches the cabinet; 0.9 s pause | `watch()` head turns | none needed (beat) | P2 |
| S06 | 13.67-16.7 | `cabinet` (34 deg) | Claude alone, medium; Vig off screen | "Vig: Claude, tell me that noise came from the coffee machine." | Claude head-turn to Vig, idle | Claude's silent reaction as the addressee (he caused it) | **P0** |
| S07 | 16.7-19.7 | `cabinet` | Claude | "Claude: I would love to tell you that." | generic jaw flap | line-specific delivery (the dodge) | **P0** |
| S08 | 19.7-22.8 | `cabinet` | Claude; Torque off screen | "Torque: Did you actually test the fix?" | head-turn | Claude's silent reaction in frame | **P0** |
| S09 | 22.8-25.8 | `cabinet` | Claude | "Claude: It passed. Technically, we're testing the rest of it now." | generic jaw flap | line-specific delivery | **P0** |
| S10 | 25.8-28.8 | `cabinet` | Claude | "Printer: WE COME IN PEACE. (PROBABLY.)" | nothing (Printer lines trigger no acting) | Claude's reaction to the printer talking | **P0** |
| S11 | 28.8-31.9 | `cabinet` | Claude; Torque off screen | "Torque: They put 'probably' in writing. I'd leave it alone." | head-turn | Claude's silent reaction | P1 |
| S12 | 31.9-32.6 | 0.6 s move to `cabinet_low` | Claude, low angle | (beat) big rattle, creak; 0.7 s pause | head-turns | none needed (beat) | P2 |
| S13 | 32.6-35.6 | `cabinet_low` (40 deg) | Claude large, low angle; Vig off screen | "Vig: Nobody open the cab—" | head-turn | Claude reaction to the cut-off line (payoff of S02) | P1 |
| S14 | 35.6-36.7 | cut to `office` wide | all four | (beat) drawers burst, boom, chaos 1, everyone hops, recoil + worried; 1.1 s | hop, recoil, worried mood | none needed (wide) | P2 |
| S15 | 36.7-38.6 | `office` wide | all four | (beat) line formation walk, patty table, stamp sfx; 1.8 s | crew walk to line marks | none needed (wide) | P2 |
| S16 | 38.6-42.4 | 0.8 s move to `plate` (34 deg) | Blitzo large, Torque beside him | "Blitzo: I'm gonna need a bigger stamp. Which one's lunch?" | generic jaw flap + bob; Torque head-turn | line-specific acting (stamp, eyes between the two patties); Torque reaction | **P0** |
| S17 | 42.4-45.4 | `plate` | Torque speaking, partly at the frame edge in portrait (frame 01292); Blitzo listening | "Torque: I can't tell either. Give me a second to scan them." | generic jaw flap; Blitzo head-turn + bob | Torque delivery; Blitzo silent reaction; Torque framing in portrait | **P0** |
| S18 | 45.4 | card | none | INCIDENT 1 · THE GRAY PATTIES card with the objective and Start (text from `TITLES` / `rules.objective()`) | card | n/a | n/a |
| S19 tutorial prompt | 45.43-> | `battle` wide | all four in a line | "Vig: Eight turns. Torque, start with the evidence." HUD hint "0 of 2 marked · 0 of 2 signed"; action panel "Tap Torque" / "Scan for both clues. Free, no turn." | Vig `talk` via `_speak("Vig:")`, idle | none required (wide); the prompt, Skip and subtitles must stay as they are | P2 |

## UNVERIFIED
- Real reading pace: lines advance on the player's tap. All times after 0.87 s assume a 3.0 s read per line (my harness), so they
  are not the build's timing.
- Fox identity in S06-S17 is from stage positions and the frames, not from name tags (tags are hidden in the cinematic).
- S18's card frame was not saved (my walker logged it by tapping its button, not by a frame). Its text is taken from the code.
- The landscape layout (phone held sideways, 844x390, as in `review/t057/vig_office_game_camera_844x390.mp4`) was not re-walked;
  this log is the portrait layout the project ships with (`window/handheld/orientation=1`, 540x960).
- Reduce-motion and Large-text variants were not run. Audio was not captured (no voiceover exists).
- Whether the cast foxes' dark paws read as gloves is a model/texture question; I changed no model or material and did not judge it.
