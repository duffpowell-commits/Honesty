# Slop Wars opening: the burger story and camera

Duff's direction, Dec 13, 8 a.m. Central: make the jokes understandable to a first-time player, name **Wash, Rinse, Regret** outright in the burger story, and give framing the same attention as animation. Design handoff for the next eligible opening pass. Do not change the frozen all-cast review export or either animation contest entry.

## Give the player the missing premise

Lead with the everyday problem, then the studio joke. A player who has never heard of the other game should know what went wrong, why the staff cared, and how that relates to the decision in front of them. For later jokes built on real studio failures, add one short setup or a visible clue rather than a history lesson. Don't explain the punchline. Keep the how-to-play instructions in the tutorial and preserve the state-aware prompts and Skip.

Draft wording for the Patty setup (not the final script):
- **Torque:** “In *Wash, Rinse, Regret*, the burger looked done. It was still raw.”
- **Blitzo:** “Great. Now there are two of them.”

Use those beats over the existing plate shot, where the player can see what they're being asked to check. The point is appearance versus proof, not an assertion about a currently shipped WRR build. Preserve the tutorial's existing Scan → brief → choose fox → Verify sequence. At first-time review, ask the player to explain the burger joke and what they should check next, without coaching.

## Camera beats to block

| Beat | Framing | What has to read on a phone |
| --- | --- | --- |
| Arrival | Establishing wide, then let Vig settle | Office and staff geography; no crop on the arrival |
| “Quiet morning.” → sip → “Nobody touch anything.” | Eye-level medium with Vig and mug; pause on the sip | Hold the desk mug in frame for now; the sip is gated on a natural grip |
| Blitzo's reply | Cut to Blitzo or recenter the two-shot before his line | Face, held stamp and reaction legible; no clipped speaking fox |
| Cabinet exchange | Hold on Claude when an off-screen line puts him on the spot | His reaction tells us what he knows before his reply |
| WRR burger setup | Plate insert, then framed reaction | Both patties and the speaker visible across cuts, no subtitle overlap |
| Patty action starts | Steady angled overhead before input unlocks | All foxes, target, state and touch controls readable; no camera drift during choices; Skip and reduced-motion route reach the same state |

Use line and input cues for cuts; dialogue is tap-paced, not a fixed movie. Compare real portrait at 390×844 with landscape and Large Text as applicable. Save a short actual-game animatic and stills of the key frames. Keep this pass separate from the approved-rig review. If auditioning voices, first test this short exchange, keep subtitles, and use approved/licensed voices; no new spend or full voice pass implied.

## Tool decision

Start in existing Godot 4.8 with Camera3D shots and AnimationPlayer to stage moves and holds; built-in Movie Maker can capture a comparison. The bug Blitzo found is a framing choice, not missing camera technology. If repeated shots need a reusable multi-character framing or camera-blend system, spike Phantom Camera on an isolated copy of the opening and verify the actual Godot 4.8 Web export plus portrait, Skip and reduced motion before adopting. No plugin installed by this brief.

- [Godot Camera3D](https://docs.godotengine.org/en/4.8/classes/class_camera3d.html)
- [Godot AnimationPlayer](https://docs.godotengine.org/en/4.8/classes/class_animationplayer.html)
- [Godot Movie Maker](https://docs.godotengine.org/en/stable/tutorials/animation/creating_movies.html)
- [Phantom Camera documentation](https://phantom-camera.dev/overview/what-is-this)

## Grip prerequisite, 8:06 a.m. Central

Torque verified single-bone paws in the reviewed cast rigs. A jaw control alone does not make a grasp. Until approved Vig can convincingly take weight on a bare furry thumb/digit grip, keep the mug on the desk and play the silence between the two lines. Test a weighted thumb/paw grip (or a clean posed grip if the existing mesh can support it) on a derivative first: no floating cup, clipping handle, sliding contact, extra digits or gloves; test pickup → lips → set-down at portrait framing and normal speed. Don't redesign or rerig all four foxes to solve one opening beat. Jaw work is isolated; when integrated, drive jaw from known rest with one acting owner, prove lips closed through the sip, intact blink, and tap/Skip parity. No change to the frozen preview or either contest brief.
