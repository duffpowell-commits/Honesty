Base source: Honesty a53486b301d85ea37744706ecd6ab9ddea4deada (PR \#9, codex/t062-tutorial-feedback), project/episode/episode.gd plus the spoken strings in rules.gd.  
Blueprint: "Slop Wars — Director Rewrite & Animation Blueprint (4.8)", doc 1LLWinBX1g9AnmsnWhnBzCNK\_H6xkfGnv0iuSFoUuvJY. Used for facts and rules, not phrasing.  
Script-only draft. No code, mechanics, costs, hints or HUD text changed.  
False Green is the version Duff read, unchanged.  
\[NEEDS ANIM\] beats (4): 1\) Blitzo's lunch bag and sandwich prop; 2\) stamp pad prop with Torque's paw on it and Blitzo laying the stamp down; 3\) the returned build folder with a sticky note (False Green, Ship branch); 4\) Vig's phone during the outage (fallback: hold\_out pose, Duff as an off-screen voice).

## How to read this draft

Speaker names are in capitals for the table read. In runtime form each line is "Vig: text", and the speaker's name has to come first, because the HUD only reads a name in the first 12 characters.  
Stage directions in \[brackets\] use only what the build already performs. Where it helps, the existing call is in (parentheses): stage.play poses (stamp\_up, stamp\_down, write, think, type, point, reach, stop, sign, sticker, check\_hands, present, hold\_out, cross, facepalm, head\_grab, shrug, recoil, slump, arms\_up), moods (worried, happy, smug, angry), shots (desk\_row, cabinet, cabinet\_low, plate, party, threat, battle, finale, office, label, ending), plus rattle\_cabinet, open\_drawer, show\_table, sync\_board, sync\_hydra, sync\_mobs, sync\_creep, set\_chaos, set\_offline, set\_fable, close\_up, sweep, burst, boom, jolt, hop, watch, go/place (cab\_side), emote("Celebrate"), draper\_pass, and the sfx set (tap, good, bad, boom, stamp, whoosh, down, up, print, win, lose, scan, creak).  
Action results (the lines that play after a turn) keep their exact %d / %s slots and every mechanical clause, for example "+%d Context", "-1 Context", "Still missing: ...". Lines marked UNCHANGED are HUD or rules text and are reproduced as they are.  
Running thread: Blitzo's lunch. He asks which patty is lunch, gets the sandwich out at False Green, still hasn't eaten by the Backlog, and asks Fable to warm it up at the cleanup.  
Not changed and not repeated here: every choice card and its labels, the incident title cards and objectives, the coach hints (NUDGES and POINTERS), the DEADLINE / OUT OF TURNS / RELEASE SLIPPED / SHIPPED / EPISODE COMPLETE cards, the lose\_line sub-lines, and the action button labels.

## 1\. Opening: the cabinet opens  (opening())

\[Desk row. Vig writes. Blitzo stamps the empty desk once, then props his chin on his paw. Torque thinks. Claude types.\] (desk\_row; V write, B stamp\_up/stamp\_down/think, T think, C type)  
VIG: Quiet morning. Nobody touch anything.  
BLITZO: No bugs since nine. I feel unwell.  
CLAUDE: I touched one thing. The printer driver, the blank pages. It was one line, and it's fixed.  
\[Across the room the printer clunks. The cabinet rattles. Every head turns toward it.\] (cabinet; rattle\_cabinet 0.35; sfx print; watch cabinet)  
VIG: Claude. Say that was the coffee machine.  
CLAUDE: I'd love to. It wasn't.  
TORQUE: When you say fixed. Did you print anything after?  
CLAUDE: It passed. And it's printing now, so we're finding out.  
PRINTER: WE COME IN PEACE. (PROBABLY.)  
TORQUE: I'd want "probably" crossed out before anybody opens anything.  
\[Low on the cabinet. It shakes hard. A long creak.\] (cabinet\_low; rattle\_cabinet 1.0; sfx creak)  
VIG: Nobody open the cab...  
\[All three drawers burst open. Everyone jumps back.\] (open\_drawer x3; burst big; boom; sfx boom; set\_chaos 1; hop x4; everyone recoil, worried)  
\[The team lines up at the table. Two gray patties sit on a plate.\] (formation line; show\_table; sfx stamp 0.6; plate)  
BLITZO: \[He raises the stamp over one patty, then over the other.\] Which one of these is lunch? (stamp\_up)  
TORQUE: Neither, until I've scanned them. The labels say they're different. They look exactly the same.  
Note: Vig's and Blitzo's first lines are kept on purpose. The blueprint's Director's lock names them as lines that already land.

## 2\. Incident 1: The Gray Patties  (battle "patty")

Opener (OPENERS.patty):  
VIG: We've got eight turns before this goes out. Torque first.

Action results (rules.gd \_patty\_act):  
Scan: TORQUE: “Same shape, same gray, different labels. Now I know who each one needs.”  
Brief: VIG: “Raw gets one glint. Cooked gets three grill bars. That's the spec, and it isn't changing.”  
Glint on RAW (right): BLITZO: “Raw one glints. So that one's not lunch.” He adds the glint.  
Glint on COOKED (wrong): BLITZO: “That was the cooked one, wasn't it.” It looks wet now. Nobody wants it.  
Sear on COOKED (right): CLAUDE: “Three bars, evenly spaced. I measured.” He inks them on.  
Sear on RAW (wrong): CLAUDE: “That one was raw.” It has grill marks now. It's still raw.  
Verify with no brief (free lesson): TORQUE: “Signed against what? Nobody's written down what right looks like.” He looks at Vig.  
Verify: TORQUE: “Same two samples, same spec. I can sign %d of 2.”  
Coffee: Coffee. Blitzo checks the mug for a label first.  
Turn-end and sync text (“Scheduled sync complete.”): UNCHANGED.

## 3\. False Green  (greenlight(), the version Duff read)

\[Patty's report is filed. Blitzo has his lunch bag open on the counter. Claude taps rerun on the build board without looking up.\]  
CLAUDE: I'm running everything once more, just so nobody can say we didn't. Then the counter's all yours.  
\[The board lights before Claude's paw leaves the button. Four green. 0.0 seconds.\]  
BLITZO: Well, look at that. All four. \[He sets the sandwich down and pulls the stamp toward him.\] Pass me the pad. I can have this out the door before the bread goes soft.  
\[Torque slides the stamp pad across the counter, toward himself, and leaves his paw flat on top of it.\]  
BLITZO: Torque.  
TORQUE: How long does the patty check take? The real one. The one we just sat through.  
CLAUDE: About a minute, when the labels are clean. But that's the thing. They're clean now. Maybe everything else was already fine, and it just knew.  
\[Torque reaches over and taps the 0.0 on the board with one claw.\]  
CLAUDE: Okay, it's fast. Fast isn't wrong.  
BLITZO: Fast is the nicest thing that's happened to me all week. I've been staring at gray patties since nine. I'd like to stamp one green thing and eat one warm thing, in that order.  
TORQUE: Give me a minute and you can do both.  
CLAUDE: It says passed. All four of them. I'm not going to pick a fight with a board that agrees with me.  
\[Torque lifts his paw off the pad. Blitzo raises the stamp and holds it there, a few inches up. He looks over at Vig.\]  
\[Vig looks back at him. Then at the board. Then at the stamp. He folds his arms and waits.\]  
▸ Ship it / Torque, look at this  
If Ship it: \[The stamp comes down. Thunk. The build goes out.\] \[Four seconds later the folder slides back across the counter with a sticky note on top: "SAVE quits the game." The chaos meter climbs. All four foxes lean away from the folder.\] BLITZO: I stamped that. It was green when I stamped it. CLAUDE: It was green. \[He pulls the folder over and opens it.\] So what was it checking? Because it wasn't the save button. \[Blitzo looks at his sandwich, then slides it to the far end of the counter. Torque turns to the board.\]  
If Torque, look at this: \[Blitzo holds the stamp up a second longer, then lays it on its side next to the pad. The pad stays clean.\] BLITZO: Fine. But it's not cold yet. Be quick. \[Torque turns to the board. Claude leans in beside him.\] CLAUDE: If it holds up, I'm telling everyone it was fast because I'm good at this.

Staging map to existing calls (for Vig/Codex, not read aloud):  
Board lights: sync\_board 4x green, sfx whoosh, watch light\_at(1), threat shot, sfx good, boom green. Blitzo pulls the stamp: stamp\_up. Torque taps the 0.0: point toward the board. Vig folds his arms: cross. The card is the existing card() call, title, sub, body and buttons unchanged. Ship branch: stamp\_down \+ sfx stamp; the existing narration line ("The build goes out. Four seconds later it comes back with a note: “SAVE quits the game.”") stays as the strip text for the returned folder; set\_chaos(carry), burst, sfx bad, toast "CHAOS \+1", everyone recoil/worried. Look branch: no stamp, no chaos and no state change. Only the two lines and staging are new.  
\[NEEDS ANIM 1\] lunch bag and sandwich. \[NEEDS ANIM 2\] stamp pad with Torque's paw on it; Blitzo laying the stamp on its side. \[NEEDS ANIM 3\] returned folder with sticky note.  
Behavior kept: stats.shipped \= Ship only; carry \+1 on Ship only; both paths go to dress("green") and the same nine-turn incident, which starts unscanned with Read the evidence still free.

## 4\. Incident 2: False Green  (battle "green")

Opener (OPENERS.green):  
VIG: Nine turns. Torque reads the board first. Then we can talk about stamps.

Action results (rules.gd \_green\_act):  
Read the evidence: TORQUE: “Every light says passed. Here's what each one actually did.”  
Stamp it PASSED, first time: BLITZO: “It's green.” STAMP. The board prints PROOF OK four times. Torque looks at the stamp, then at Blitzo.  
Stamp it PASSED, again: Blitzo stamps it again. Nothing changes except the ink.  
Break Patty labels (real pass, wrong call): Blitzo swaps the patty labels to see if the test catches it. It catches it. Now they're swapped.  
Break Save button (fake, right): BLITZO: “Watch.” He presses SAVE. The game quits. “There it is. That test never ran.”  
Break Studio logo (fake, right): Blitzo holds the real logo up beside the screen. “It's been checking the logo against itself.”  
Break Lunch (real pass, wrong call): Blitzo re-tests lunch with one big bite. Lunch passes. It always did. That was half his sandwich.  
Vig pins the logo reference (right): VIG: “This is the actual logo.” He pins the real sheet beside the light. “Now it's got something to fail against.”  
Claude wires the save test (right): CLAUDE: “The save test was never plugged in.” He plugs it in, watches it fail, fixes the button. “Torque, can you check it?”  
Vig on the save test (wrong): VIG: “I've written the save test a brief.” The test still doesn't run. It does have a brief now.  
Claude on the logo test (wrong): Claude wires the logo test to a copy of the logo. It passes with total confidence.  
Re-run with evidence: TORQUE: “Ran it again, with evidence. %d real pass%s.”  
...and if a fake pass is left: He points at the board. “There's one more up there I don't believe.”  
Coffee: Coffee. The board gives the mug a green light. Torque doesn't believe that either.  
Note: in the Ship branch the board looks the same at the start of the incident, so nothing here depends on the choice.

## 5\. The Hydra comes out  (belch())

\[Party shot. The board behind them now shows two proven lights and two that were always real.\]  
TORQUE: The two fake passes are real now. I left the other two alone. They were telling the truth.  
CLAUDE: Good, because I've cleared the desk. \[He sweeps a paw over the empty desk.\] Every reject from this morning is filed. Old logos, the green fur, all of it. (present)  
VIG: Filed where?  
CLAUDE: The bottom drawer. The one that says No.  
\[The cabinet shudders. A long creak. Every head turns.\] (rattle\_cabinet 0.6; sfx creak; watch cabinet; cabinet)  
CLAUDE: It's never done that with paperwork before.  
\[The cabinet blows open. The board goes dark. Five heads rise out of the drawer. The team jumps back.\] (rattle 1.0; burst big; boom; sfx boom; hide\_board; sync\_hydra; set\_chaos \+1; everyone recoil, worried; threat)  
TORQUE: That's us. That's all of us.  
BLITZO: \[He points.\] That one's me. Green. I said no to green. I put it in writing. (point)  
CLAUDE: And that's the logo we threw out. I put them away so they'd stop being in the way.  
VIG: Well, now they're in the way. \[He looks at Torque.\] Before anyone touches one, I want to know what's wrong with each.

## 6\. Incident 3: Drift Hydra  (battle "drift")

Opener (OPENERS.drift):  
VIG: Ten turns. Find out whose each head is. Torque signs after.

Action results (rules.gd \_drift\_act, \_drift\_line):  
Scan: TORQUE: “Five heads. Two are just ugly, mine and Draper's. Three are broken, and each one's broken differently.”  
Tape: Blitzo tapes its mouth shut. “Temporary.” He adds a second strip.  
Verify: TORQUE: “Checked against the reference. %d head%s signed off.”  
Sweep that fixes the buttons: FABLE: “The buttons were wired to each other.” Cyan lines cross the room. “Fixed, and labelled, so it stays that way. Torque?”  
Sweep, buttons already done: FABLE: “Diagnostics.” Every head gets a cyan label. He's pleased with the labels.  
Claude starts the rewire (triggers the outage): CLAUDE: “On it. I'll just rewire the...” He stops mid-reach. His status light goes gray.  
Right fox, Logo head: VIG: “This is the logo.” He slaps the real sheet on its forehead. The head droops.  
Right fox, Button head: %s: “SAVE saves. QUIT quits. I've labelled them.” The head goes quiet. “Torque, check it?”  
Right fox, Green head: BLITZO: “Found it. The test was only checking that the test exists.” STAMP.  
Vig on Buttons (wrong): VIG: “I've given the buttons a brief.” The buttons read it. There are more buttons now.  
Vig on Green (wrong): VIG: “Acceptance criteria.” The green head accepts them. It accepts everything.  
Blitzo on Logo (wrong): Blitzo stamps the logo REJECTED. It grows a second logo, more rejected than the first.  
Blitzo on Buttons (wrong): BLITZO: “I'll report it by pressing it.” He presses it. It's QUIT. It's always QUIT.  
Claude/Fable on Logo (wrong): %s rewires the logo. It's animated now. Nobody asked for that.  
Claude/Fable on Green (wrong): %s speeds up the fake test. It passes faster now.  
Turn end, fix wears off: The unverified fix on %s wears off. Blitzo turns to Torque. Torque was already looking at him.  
Turn end, Button Drift: Button Drift mashes QUIT. Somewhere, a document closes without saving.  
Turn end, outage starts: Claude stops mid-sentence. His status light goes gray.  
Coffee: Coffee. The Hydra watches every mug. Blitzo drinks his facing it.  
Payday countdown toast (“Payday in %d”): UNCHANGED.

## 7\. Outage: three turns without Claude  (outage())

\[Claude freezes. His status light is gray. Close on his face.\] (set\_offline; sfx down; jolt; face\_up C; watch Claude)  
\[The strip first shows the outage line from the turn above, as now.\]  
BLITZO: Claude? \[He points at Claude, then at Torque.\] Is he thinking, or is he broken? (point)  
TORQUE: Neither. He's off. The budget ran out.  
VIG: \[on the phone\] Duff. Claude's gone gray, and the cabinet has heads. \[NEEDS ANIM 4: phone; fallback hold\_out\]  
DUFF (on the phone): Give me three turns. Don't open anything else.  
VIG: You heard him. It's the three of us for a bit.  
BLITZO: Fine. Show me what's falling apart and I'll tape it.  
HUD line after: UNCHANGED (“Claude is offline for three turns. Tape can hold Button Drift. Scan costs 1 Context and no turn.”).  
Note: Duff is a voice on the phone only, as in the current build and the blueprint. He is not a fifth performer.

## 8\. Fable returns  (fable\_returns())

\[Close on Claude. A bright chime.\] (close\_up C wide; sfx good 1.5)  
DUFF (on the phone): Payday. He's back. He might be a bit different.  
\[A cyan flash. Claude's light comes back on, and he's Fable now. Same face, same coat, tools unfolding around his paws. He hops, then looks at his hands.\] (boom cyan; sfx up; set\_offline false; set\_fable; hop; crew face cue; close\_up; check\_hands; holo on; watch Claude)  
FABLE: Oh. There's a lot more of me than there was. \[He looks past them at the heads.\] Hang on. I can see where the wrong ones are coming from.  
TORQUE: Good. You fix, I check. Like this morning.  
FABLE: Please. I'd rather not make five more.  
HUD line after: UNCHANGED (“Fable is online. His diagnostic sweep costs two Context and its fixes don’t wear off.”).

## 9\. What piled up  (pileup())

\[Party shot. The Hydra is gone.\]  
FABLE: Did I miss anything?  
BLITZO: Not much. We pushed a few things to after lunch.  
\[The middle drawer creaks open by itself.\] (rattle 0.5; open\_drawer 1; sfx creak; watch drawer; cabinet\_low)  
FABLE: I was gone three turns.  
VIG: We had meetings.  
\[The drawer spits out two Ticket Ticks. Everyone jumps back.\] (burst big; boom; sfx boom 1.2; hide\_hydra; sync\_mobs; set\_chaos \+1; everyone recoil, worried; threat)  
BLITZO: I still haven't had lunch. How is it already after lunch?  
TORQUE: \[His eyes stay on the Ticks.\] There are two of them. Let's see if it's still two after a turn.  
Note: “I was gone three turns.” / “We had meetings.” are kept because the blueprint's Dec 11 refinement says to keep them. Everything else is new.

## 10\. Incident 4: Backlog Wave  (battle "backlog")

Opener (OPENERS.backlog):  
VIG: Sixteen turns. Three waves. One thing at a time.

Action results (rules.gd \_backlog\_act, \_mob\_line):  
Scan the wave: Torque switches the scanner on and leaves it on. “I want to see what they do between turns.”  
Root cause: Blitzo pulls one bent staple out of the feeder. %d Tick%s cleared.  
Diagnostic sweep: Fable runs a sweep through the pile. “Three tickets in a coat. Two are the same ticket. One was done years ago.” The Brute folds.  
Sign-off refused: TORQUE: “I'm not signing. I can count %d from here.”  
Wave three signed: TORQUE: “Wave three's clear, and nothing's come back. Signed.”  
Wave 1 or 2 signed: TORQUE: “Wave %d's clear. Signed.” The team breathes: \+%d Context. The cabinet coughs up wave %d.  
Vig on a Tick: VIG: “That's a duplicate. Parked.” The Tick pops.  
Blitzo on a Tick: Blitzo stamps a Tick flat. “One.”  
Claude/Fable on a Tick: %s closes the ticket by actually doing it. The Tick looks offended.  
Vig on the Leech: VIG: “We're done here.” He cuts the thread mid-sentence. The Leech lets go of everyone's Context.  
Blitzo on the Leech: Blitzo stamps the Leech. It loves the attention. It replies to everyone.  
Claude/Fable on the Leech: %s answers the thread. The thread answers back, twice.  
Vig on the Brute: Vig parks the Brute. It was already parked. That's how it got so big.  
Blitzo on the Brute: Blitzo stamps the Brute. It's been stamped before. It kept every one.  
Claude/Fable on the Brute, layer: %s does the oldest ticket in the pile. One layer down, %d to go.  
Claude/Fable on the Brute, last layer: %s does the last ticket. No Brute. Just a tidy stack.  
Turn end: “The Context Leech drinks. \-1 Context.” UNCHANGED. Brute: “The Backlog Brute drops a ticket dated three years ago.” Ticks: “The Ticks file a duplicate.” / “The Ticks file a duplicate. There's no room. It spills.” UNCHANGED.  
Coffee, Ticks on the floor: Coffee. A Tick files a ticket about the mug.  
Coffee, no Ticks: Coffee. For once, nobody files anything about it.

## 11\. The printer has a roadmap  (creep\_rises())

\[Party shot.\]  
TORQUE: Three waves, three signatures. That's the backlog done.  
VIG: Then it's patch notes, and we go home.  
FABLE: I sent the closed tickets to the printer. I'd like a copy on paper this time, so we can show we did it.  
\[The printer starts up. The cabinet hums along with it.\] (rattle 0.5; sfx print; watch printer; cabinet)  
BLITZO: \[He reads the first page.\] "Multiplayer stapler." Who staples with other people?  
PRINTER: STAPLER MATCHMAKING.  
\[The printer heaves itself up into the Scope Creep. Everyone jumps back.\] (sync\_creep; boom; sfx boom 1.3; burst at printer; everyone recoil, worried; threat)  
VIG: \[He takes the signed sheet off Fable's stack and nothing else.\] That's our copy. Everything after it, we don't owe anybody.

## 12\. Final incident: Scope Creep  (battle "scope")

Opener (OPENERS.scope):  
VIG: Fourteen turns. What has to ship, ships. The rest waits.

Action results (rules.gd \_scope\_act, \_park\_line, \_build\_line):  
Scan: TORQUE: “Tagged. MUST SHIP in green, NOBODY ASKED in red. I'll tag the new ones as they come out.”  
Scope freeze: Vig puts a foot on the printer's plug. “Two turns. That's all you get.”  
Park a MUST (wrong): Vig parks the %s. Torque taps its green tag without a word. It crawls back into the queue.  
Park Multiplayer stapler: VIG: “Multiplayer stapler. Parked. It can staple on its own.”  
Park Stapler matchmaking: VIG: “Stapler matchmaking. Parked. It'll find someone.”  
Park Make the logo bigger: VIG: “The logo stays the size it is. Parked.”  
Park Coffee machine battle pass: VIG: “A battle pass. For the coffee machine.” He parks it without reading the rest.  
Park Dark mode for the cabinet: VIG: “Dark mode for the cabinet. We call that shutting the drawer.”  
Park One more thing: VIG: “‘One more thing’ is never one thing. Parked.”  
Build Credits line: %s: “The credits line was missing.” He puts the names back.  
Build SAVE button: %s: “SAVE says SAVE. Second time today I've fixed that button.”  
Build Patty labels: %s: “RAW. COOKED. On the label this time.”  
Build an extra (wrong): %s: “Built the %s.” It works. Nobody asked for it. The Creep grows an arm to hold it.  
Fable sweep, musts found: FABLE: “%d of these have to ship.” Done before he's finished the sentence. “The rest can sit.”  
Fable sweep, none: FABLE: “Nothing on this tray has to ship.” A beat. “Not one.”  
Root cause, no extras (wrong): Blitzo looks for a root cause. There isn't one. It's just work. He takes it personally.  
Root cause, extras: Blitzo parks %d extra%s in one go.  
Verify & ship, clear: TORQUE: “Credits, buttons, labels. Tray's clear.” He uncaps the pen. “Signing.”  
Verify & ship, refused: TORQUE: “Not signing.” \+ the reason text (“The tray isn’t clear.” / “Still missing: ... .” / “And clear the tray.”), UNCHANGED.  
Coffee: Coffee. The printer prints a receipt for it.

## 13\. Finale: the release  (finish())

\[Finale shot. Four stations. Torque holds the unsigned proof. The Creep looms behind the printer.\] (cut finale; creep\_goal 1.0)  
TORQUE: Credits, buttons, labels. I've checked all three against the brief.  
VIG: Then that's everything we promised. All four of us on this one.  
TORQUE: UNCHANGED, because it carries the spare-call count: “Clean closes this morning: %d of 5\. That buys %s wrong call%s here. Not %s.”  
HUD line: UNCHANGED (“Everyone in. One release, in the order that works. Wrong calls to spare: %d.”). Buttons unchanged.

Out of turn:  
Torque tapped early: \[Torque holds up a paw.\] TORQUE: I go last. Closed, found, fixed, then me. Otherwise I'm signing a guess. (stop)  
Fable tapped first: FABLE: I can't patch it while it's still printing. (check\_hands)  
Fable tapped before Blitzo: FABLE: Patch what, though? We don't know what's causing it yet. \[He looks at Blitzo.\] (check\_hands)  
Blitzo tapped before Vig: BLITZO: I can't find the cause with it still printing at me. \[He looks at Vig.\] (stamp\_up)

Each fox's question (RELEASE ask; answer buttons unchanged):  
Vig: VIG: The last ticket on the tray says “Add a battle pass.”  
  wrong, Build it quickly: VIG: That was the Creep talking. I heard it come out of my mouth.  
  wrong, Ship it half done: VIG: Nobody ships half a battle pass. Nobody should ship a whole one.  
Blitzo: BLITZO: Forty tickets in the feeder, and they're all about the same jam.  
  wrong, Stamp all forty: BLITZO: Stamped one. There are forty-one now.  
  wrong, Close the lid: BLITZO: Lid's shut. It's printing through the lid.  
Fable: FABLE: There's one bent staple in the feeder. I've got a patch ready.  
  wrong, Rewrite the driver: FABLE: Rewriting the driver is how this morning started. One line.  
  wrong, Patch, call it done: FABLE: An unchecked fix wears off. I've met the Hydra.  
Torque: TORQUE: Board says ALL CHECKS PASSED. 0.4 seconds.  
  wrong, Sign. It's green.: TORQUE: 0.4 seconds. I've seen that light before.  
  wrong, Stamp it PASSED: TORQUE: A stamp's just ink. \[He looks at Blitzo. Blitzo puts the stamp down.\]  
(The green “As this morning” mark logic is unchanged, including Torque losing it if False Green was shipped.)

Each fox commits:  
Vig, Scope closed clean: VIG: Scope's closed. Nothing else goes in. (stop)  
Vig, Scope had a wrong call: VIG: Scope's closed. I've put it in writing, so it stays closed.  
Blitzo, Backlog clean: \[He holds up one bent staple.\] BLITZO: This. All morning, it was this. (stamp\_up, stamp\_down)  
Blitzo, Backlog had a wrong call: \[He holds up one bent staple.\] BLITZO: This. All morning. Even the ones I stamped by mistake.  
Fable, Drift clean: FABLE: Patched. Torque? (check\_hands; sweep)  
Fable, Drift had a wrong call: FABLE: Patched. I read the diagnostics properly this time. Torque, would you check it?  
Torque, False Green not shipped: TORQUE: Checked against the brief. Signed. (sign)  
Torque, False Green shipped (stats.shipped): TORQUE: Checked against the brief. Signed. \[He glances at Blitzo.\] That one took a minute.

HUD: UNCHANGED (“All four are in.”, then the SHIP IT / Together button).  
\[SHIP IT. Everyone throws their arms up. The Creep collapses. SHIPPED stamps across the screen. Each fox celebrates in his own way. Draper walks past behind them, cane planted, and gives a small nod.\] (everyone arms\_up, happy; burst; boom; sfx boom, win; hide\_creep; hud stamp SHIPPED; emote Celebrate x4; draper\_pass; office)

## 14\. Cleanup  (finish(), after SHIP IT)

BLITZO: Fable. Do any of those new tools warm up a sandwich?  
FABLE: I could look into it. After this. \[He turns his tools on the room. Cyan light sweeps the floor. All three drawers slide open, and the mess files itself away.\] (check\_hands; sweep; open\_drawer x3 0.8; set\_chaos 0; formation desk; sfx whoosh)  
\[The drawers ease shut.\] (open\_drawer x3 0.0)  
VIG: Gently. All three.  
Card: SHIPPED results card, UNCHANGED.

## 15\. Ending: the label  (ending())

\[Ending shot. The office is clean and quiet.\] (ending)  
The room is quiet again.  
\[The top drawer slides open an inch on its own. A small creak.\] (open\_drawer 0, 0.3; rattle 0.25; sfx creak; watch drawer; cabinet)  
VIG: Leave it.  
\[Blitzo jogs to the cabinet and presses a QA label onto the drawer.\] (go cab\_side run; place cab\_side; label; sticker; qa\_label show; sfx stamp 1.3)  
BLITZO: Passed.  
\[The drawer opens a little further. Nobody moves.\] (open\_drawer 0, 0.45; rattle 0.15)  
Card: EPISODE COMPLETE, UNCHANGED.

## Notes for Vig

1\. Lines kept on purpose from the blueprint, which locks them (the brief said not to reuse sample lines, but the blueprint says keep these): "Quiet morning. Nobody touch anything.", "No bugs since nine. I feel unwell.", "I was gone three turns.", "We had meetings." Also kept: the "WE COME IN PEACE. (PROBABLY.)" and "STAPLER MATCHMAKING" printouts, and the phrase "multiplayer stapler". Every other line is new.  
2\. Duff speaks three times, only as a voice on the phone, the same as the current build.  
3\. False Green, Look branch: the build currently plays no lines there. This draft adds two lines and staging but no state change. Ship branch: the current narration line stays as strip text, under the returned-folder staging.  
4\. A few action results used to have two speakers in one strip, which the HUD labels with the first name only. This draft gives each one a single speaker, or a speaker plus narration.  
5\. The Torque spare-call line, the outage and Fable HUD lines, the finale HUD lines, all cards, hints, objectives, costs and button labels are untouched.  
6\. rules.gd win\_line() isn't called anywhere in episode.gd at a53486b3, so it's left out.  
7\. No line uses an em-dash. Vig's interrupted line ends in "..." instead.