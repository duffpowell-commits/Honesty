Source version: Honesty 48b52a12fdba781ed7e22d7acb9071ea45dd8cb1 (codex/t062-card-title, the newest T-062 source; Torque's scoped Large-text PASS, Dec 13 \~01:20 UTC). Files read: project/episode/episode.gd, rules.gd, hud.gd. Every dialogue string in this head matches a53486b3 (PR \#9). ee9bce9 and 48b52a1 only changed coach hints and card layout.  
Docs read: director blueprint 1LLWinBX1g9AnmsnWhnBzCNK\_H6xkfGnv0iuSFoUuvJY, revision AHj4eMT20O46MQs1jGfXg-P4eskBFUjmVEl8Pl7tKDZi6b0TxJLn9s3cyfkDpg3q6S4O2\_Wj1LyN7pkjudhtTEv154dqOOk5E4T1yUiMfAo (facts only). v1 script 17oJ4a1dIusyFXSIQiQsPArmXetFHHfUNZPZX\_pwrWSs, revision AHj4eMQ33NRYlg7KU3y\_iEj8reW-Ix4W9bp2SJtrV1FGzYac0\_u9fM9T4yPec3Aex8\_9wWDZoNmkHvP2PB94zA8PKJ6JIr\_3dmFvxNGUg5k (left intact, no comments). Nexus board read from index 1,307,794 to 1,327,347, revision AHj4eMQl3fruH79DWnYZTEfs8EefiIQhpPR3Fc3lnsotZEtFvVnCO03i2lL3aLjXTVOzf4HSth52mt6W7stEGkqVUa6muWLu2kS2rDYO7wk. That range has no Vig edits or replies on v1.  
Script-only draft. No code, mechanics, costs, choices, outcomes, saves, cards, hints or HUD text changed. Every %d/%s slot is kept.  
Review route (board, Dec 12 21:58 UTC): Vig edits, a human cold read judges whether it sounds like people, and Torque tests the exact integrated build. Blitzo doesn't certify his own writing.  
Marks: \[NEEDS ANIM\] \= the build has no prop or pose for it yet. \[UNAPPROVED\] \= changes approved direction and needs Vig or Duff to accept it. No \[CONFLICT\] marks: I found no two approved directions that conflict.

## How to read this

Each scene was written first as one continuous conversation, then split into game boxes. A box is one tap-to-continue string, under about 140 characters, and starts with the speaker's name (the HUD only reads a name in the first 12 characters). Read the boxes in order to hear the conversation.  
Scene IDs are the chapter names from ORDER in episode.gd (opening, patty, greenlight, green, belch, drift, pileup, backlog, creep, scope, finish, end) plus the event scenes outage() and fable\_returns(). Branch IDs are the code's own: card choice ids ("ship", "look"), action ids from rules.gd (scan, brief, glint, sear, verify, coffee, stamp, break, pin, wire, tape, sweep, rewire, park, build, rootcause, freeze, ship) with their targets, and finale choice ids (vig, blitzo, fable, torque, do\_\*).  
Action results play after a turn and can repeat. They stay short, and they keep every mechanical clause word for word ("The team breathes: \+%d Context.", "-1 Context", "Still missing: ...").  
Untouched and not repeated here: all cards and their buttons, objectives, coach hints, HUD lines, toasts, button labels and lose lines.  
Running threads: Blitzo's lunch (opening to cleanup); "after lunch" (Backlog setup, paid off by the Brute and the finale); the save button (False Green, Hydra, Scope); Torque's "a minute" (False Green, paid off at the finale sign-off); the bent staple (Backlog root cause, paid off in the finale); Fable wanting a paper record (Scope intro, paid off in his sweep line).

## opening  (opening())

Wants: Vig wants a quiet morning. Blitzo wants something to do. Claude wants credit for his fix. Torque wants to know whether anyone tested it.  
\[Desk row. Vig writes. Blitzo stamps the empty desk once, then props his chin on his paw. Torque thinks. Claude types.\]  
B1 VIG: Quiet morning. Nobody touch anything.  
B2 BLITZO: No bugs since nine. I feel unwell.  
B3 CLAUDE: I touched one thing. The printer driver, the blank pages. One line, and it's fixed.  
\[The printer clunks across the room. The cabinet rattles. Every head turns.\]  
B4 VIG: Claude. Say that was the coffee machine.  
B5 CLAUDE: I'd love to. It wasn't.  
B6 TORQUE: When you say fixed. Did you print anything after?  
B7 CLAUDE: It passed. And it's printing now, so we're finding out.  
B8 PRINTER: WE COME IN PEACE. (PROBABLY.)  
B9 TORQUE: I'd want "probably" crossed out before anybody opens anything.  
\[Low on the cabinet. It shakes hard. A long creak.\]  
B10 VIG: Nobody open the cab...  
\[All three drawers burst open. Everyone jumps back. The team lines up at the table. Two gray patties on a plate.\]  
B11 BLITZO: \[He raises the stamp over one patty, then the other.\] Which one of these is lunch?  
B12 TORQUE: Neither, until I've scanned them. The labels say different things. They look exactly the same.  
Boxes: 12 (the code has 12). B1, B2 and Claude's "It passed." are lines the blueprint locks.

## patty  (battle "patty", rules \_patty\_act)

Opener: VIG: Eight turns before this goes out. Torque first.  
scan: TORQUE: “Same shape, same gray, different labels. Now I know who each one needs.”  
brief: VIG: “Raw gets one glint. Cooked gets three grill bars. That's the spec, and it isn't changing.”  
glint, target 0 (RAW, right): BLITZO: “Raw one glints. So that one's not lunch.” He adds the glint.  
glint, target 1 (wrong): BLITZO: “That was the cooked one.” It looks wet now. Nobody wants it.  
sear, target 1 (COOKED, right): CLAUDE: “Three bars, evenly spaced. I measured.” He inks them on.  
sear, target 0 (wrong): CLAUDE: “That one was raw.” It has grill marks now. It's still raw.  
verify with no brief (free lesson): TORQUE: “Signed against what?” He looks at Vig. Vig is still holding the pen.  
verify: TORQUE: “Same two samples, same spec. I can sign %d of 2.”  
coffee: Coffee. Blitzo checks the mug for a label first.  
The turn-2 sync clause is unchanged.

## greenlight  (greenlight(); choice card ids "ship" / "look")

Wants: Claude wants this done so he looks right. Blitzo wants to stamp and eat. Torque wants one minute. Vig wants the player to choose, so he says nothing.  
\[Patty's report is filed. Blitzo has his lunch bag open on the counter. Claude taps rerun on the build board without looking up.\]  
B1 CLAUDE: One more run of everything. Then the counter's yours.  
\[The board lights before Claude's paw leaves the button. Four green. 0.0 seconds.\]  
B2 BLITZO: Well, look at that. All four. \[He sets the sandwich down and pulls the stamp toward him.\] Pass me the pad.  
B3 BLITZO: I can have this out the door before the bread goes soft.  
\[Torque slides the stamp pad across the counter, toward himself, and leaves his paw flat on top of it.\]  
B4 BLITZO: Torque.  
B5 TORQUE: How long does the patty check take? The real one. The one we just sat through.  
B6 CLAUDE: About a minute. But the labels are clean now. Maybe everything else was already fine, and it just knew.  
\[Torque reaches over and taps the 0.0 on the board with one claw.\]  
B7 BLITZO: I've been staring at gray patties since nine. I'd like to stamp one green thing and eat one warm thing, in that order.  
B8 TORQUE: Give me a minute and you can do both.  
B9 CLAUDE: \[He leans in until his nose nearly touches the board.\] It says passed. All four. I'm not picking a fight with a board that agrees with me.  
\[Torque lifts his paw off the pad. Blitzo raises the stamp and holds it there, a few inches up. He looks over at Vig.\]  
\[Vig looks back at him. Then at the board. Then at the stamp. He folds his arms and waits.\]  
▸ CARD UNCHANGED: ALL CHECKS PASSED · 4 of 4 green · 0.0 seconds · Ship it (ship) / Torque, look at this (look)

Branch "ship" (stats.shipped \= true, carry \+1):  
\[The stamp comes down. Thunk. The build goes out.\]  
\[Four seconds later the folder slides back across the counter with a sticky note on top: "SAVE quits the game." The chaos meter climbs. All four foxes lean away from the folder.\]  
S1 BLITZO: I stamped that. It was green when I stamped it.  
S2 CLAUDE: It was green. \[He pulls the folder over and opens it.\] It just wasn't checking the save button.  
\[Blitzo slides his sandwich to the far end of the counter. Torque turns to the board.\]  
Builder note: the code's narration box ("The build goes out. Four seconds later it comes back with a note: “SAVE quits the game.”") stays as the strip text over the folder beat.

Branch "look" (no stamp, no chaos, no state change):  
\[Blitzo holds the stamp up a second longer, then lays it on its side next to the pad. The pad stays clean.\]  
L1 BLITZO: Fine. It's not cold yet. Be quick.  
\[Torque turns to the board. Claude glances at the wall clock and leans in beside him.\]  
L2 CLAUDE: One minute. I'm timing you.  
\[UNAPPROVED\] The blueprint says that on Look, "Torque turns directly to the board". The build plays no lines here, and L1 and L2 are new. If Vig wants the blueprint version, cut both and keep the staging.  
Both branches then go to dress("green") and the same nine-turn incident. The evidence is still unread and Read the evidence is still free, so no line here implies that anything has been checked.  
\[NEEDS ANIM 1\] lunch bag and sandwich. \[NEEDS ANIM 2\] stamp pad with Torque's paw flat on it, and the stamp laid on its side. \[NEEDS ANIM 3\] returned folder with sticky note (ship only).  
Boxes: 9 before the card (the code has 4), 2 on ship (code 2, plus its narration), 2 on look (code 0).

## green  (battle "green", rules \_green\_act)

Opener: VIG: Nine turns. Torque reads the board first.  
scan (Read the evidence): TORQUE: “Every light says passed. Here's what each one actually did.”  
stamp, first time: BLITZO: “It's green.” STAMP. The board prints PROOF OK four times. Torque looks at the stamp, then at Blitzo.  
stamp, again: Blitzo stamps it again. Nothing changes except the ink.  
break, target 0 Patty labels (real, wrong call): Blitzo swaps the patty labels to see if the test catches it. It catches it. Now they're swapped.  
break, target 1 Save button (fake, right): BLITZO: “Watch.” He presses SAVE. The game quits. “That test never ran.”  
break, target 2 Studio logo (fake, right): Blitzo holds the real logo up beside the screen. “It's been checking the logo against itself.”  
break, target 3 Lunch (real, wrong call): Blitzo re-tests lunch with one big bite. Lunch passes. It always did. That was half his sandwich.  
pin, Vig on target 2 (right): VIG: “This is the actual logo.” He pins the real sheet beside the light. “Now it's got something to fail against.”  
wire, Claude on target 1 (right): CLAUDE: “The save test was never plugged in.” He plugs it in, watches it fail, fixes the button. “Torque, can you check it?”  
pin, Vig on target 1 (wrong): VIG: “I've written the save test a brief.” The test still doesn't run. It does have a brief now.  
wire, Claude on target 2 (wrong): Claude wires the logo test to a copy of the logo. It passes with total confidence.  
verify (Re-run with evidence): TORQUE: “Ran it again, with evidence. %d real pass%s.”  
...if a fake pass is left, appended: He points at the board. “There's one more up there I don't believe.”  
coffee: Coffee. The board gives the mug a green light. Torque doesn't believe that either.

## belch  (belch(), the Hydra comes out)

Wants: Torque wants to report the result exactly. Claude wants credit for tidying up. Vig wants to know where the rejects went. Blitzo wants it on record that he said no to green.  
\[Party shot. Two lights on the board read proven, and two were always real.\]  
B1 TORQUE: The two fake passes are real now. I left the other two alone. They were telling the truth.  
B2 CLAUDE: And the desk's clear. \[He sweeps a paw over it.\] Every reject from this morning is filed. Old logos, the green fur, all of it.  
B3 VIG: Filed where?  
B4 CLAUDE: The bottom drawer. The one that says No.  
\[The cabinet shudders. A long creak. Every head turns.\]  
B5 CLAUDE: It's never done that with paperwork before.  
\[The cabinet blows open. The board goes dark. Five heads rise out of the drawer. The team jumps back.\]  
B6 TORQUE: That's us. That's all of us.  
B7 BLITZO: \[He points.\] That one's me. Green. I said no to green, and I put it in writing.  
B8 CLAUDE: And that's the logo we threw out. I put them away so they'd stop being in the way.  
B9 VIG: Now they're in the way. \[He looks at Torque.\] Before anyone touches one, I want to know what's wrong with each.  
Boxes: 9 (the code has 10; Torque's two opening boxes are merged into one).

## drift  (battle "drift", rules \_drift\_act / \_drift\_line / \_drift\_clock)

Opener: VIG: Ten turns. Find out whose each head is. Torque signs after.  
scan: TORQUE: “Five heads. Two are just ugly, mine and Draper's. The other three are broken, each in its own way.”  
tape: Blitzo tapes its mouth shut. “Temporary.” He adds a second strip.  
verify: TORQUE: “Checked against the reference. %d head%s signed off.”  
sweep, fixes Button Drift: FABLE: “The buttons were wired to each other.” Cyan lines cross the room. “Fixed and labelled, so it stays that way. Torque?”  
sweep, buttons already done: FABLE: “Diagnostics.” Every head gets a cyan label. He's pleased with the labels.  
rewire before the outage (triggers outage\_start): CLAUDE: “On it. I'll just rewire the...” He stops mid-reach. His status light goes gray.  
pin, Vig on Logo (right): VIG: “This is the logo.” He slaps the real sheet on its forehead. The head droops.  
rewire, Claude/Fable on Buttons (right): %s: “SAVE saves. QUIT quits. I've labelled them.” The head goes quiet. “Torque, check it?”  
stamp, Blitzo on Green (right): BLITZO: “Found it. The test was only checking that the test exists.” STAMP.  
Vig on Buttons (wrong): VIG: “I've given the buttons a brief.” The buttons read it. There are more buttons now.  
Vig on Green (wrong): VIG: “Acceptance criteria.” The green head accepts them. It accepts everything.  
Blitzo on Logo (wrong): Blitzo stamps the logo REJECTED. It grows a second logo, more rejected than the first.  
Blitzo on Buttons (wrong): BLITZO: “I'll report it by pressing it.” He presses it. It's QUIT. It's always QUIT.  
Claude/Fable on Logo (wrong): %s rewires the logo. It's animated now. Nobody asked for that.  
Claude/Fable on Green (wrong): %s speeds up the fake test. It passes faster now.  
Turn end, an unverified fix wears off: The unverified fix on %s wears off. Blitzo turns to Torque. Torque was already looking at him.  
Turn end, Button Drift mash: Button Drift mashes QUIT. Somewhere, a document closes without saving.  
Turn end, outage starts: Claude stops mid-sentence. His status light goes gray.  
coffee: Coffee. The Hydra watches every mug. Blitzo drinks his facing it.

## outage  (outage(), event outage\_start)

Wants: Blitzo wants Claude to be fine. Torque wants to state the facts. Vig wants help. Blitzo, once it sinks in, wants a job.  
\[Claude freezes. Gray light. Close on his face. The strip shows the turn's outage line first, as it does now.\]  
B1 BLITZO: Claude? \[He points at Claude, then at Torque.\] Is he thinking, or is he broken?  
B2 TORQUE: Neither. He's off. The budget ran out.  
B3 VIG: \[into his phone\] Duff. Claude's gone gray, and the cabinet has heads.  
B4 DUFF (phone): Give me three turns. Don't open anything else.  
B5 VIG: You heard him. It's the three of us for a bit.  
B6 BLITZO: Fine. Show me what's falling apart and I'll tape it.  
\[NEEDS ANIM 4\] Vig's phone. Fallback: hold\_out pose with Duff off-screen. Duff is a voice only, as in the build and blueprint.  
Boxes: 6 (code 6). The HUD line after the scene is unchanged.

## fable  (fable\_returns(), event fable\_return)

\[Close on Claude. A bright chime.\]  
B1 DUFF (phone): Payday. He's back. He might be a bit different.  
\[Cyan flash. The light comes back on, and he's Fable: same face, same coat, tools unfolding around his paws. He looks at his hands.\]  
B2 FABLE: Oh. There's a lot more of me than there was. \[He looks past them at the heads.\] Hang on. I can see where the wrong ones are coming from.  
B3 TORQUE: Good. You fix, I check. Like this morning.  
B4 FABLE: Please. I'd rather not make five more.  
Boxes: 4 (code 4). The HUD line after the scene is unchanged.

## pileup  (pileup(), into Backlog Wave)

Wants: Fable wants to catch up. Blitzo wants to look like he handled things, and to eat. Vig wants nobody to ask about the meetings. Torque wants a number that stays the same until he signs.  
\[Party shot. The Hydra is gone. Fable stands where Claude stood, tools folded, looking around like he's been away a week.\]  
B1 FABLE: Right. What did I miss?  
B2 BLITZO: Nothing. We were very careful. Anything that came up, we said "after lunch."  
B3 VIG: \[He doesn't look up from his notes.\] Some of it we said "after lunch" twice.  
\[The middle drawer slides open by itself. A creak.\]  
B4 FABLE: I was gone three turns.  
B5 VIG: We had meetings.  
\[Two Ticket Ticks drop out of the drawer and land on their feet. Everyone jumps back.\]  
B6 BLITZO: \[He moves his sandwich onto the top of the cabinet.\] It is after lunch. I just never got the lunch part.  
B7 TORQUE: \[His scanner is already up.\] Two of them. I'd like it to still be two when I sign.  
Builder notes: B3 plays Vig's write pose. B6 is \[NEEDS ANIM 1\], the lunch prop. If the prop isn't ready, play a reach pose and keep the line.  
Boxes: 7 (code 6). B4 and B5 are the blueprint's locked pair. B3 sets up the "after lunch" payoff in the Brute's turn-end line and in the finale.

## backlog  (battle "backlog", rules \_backlog\_act / \_mob\_line / \_backlog\_clock)

How it escalates: each wave adds a new kind of trouble (Ticks, then a Leech, then a Brute), and the room's chaos meter climbs on its own. The writing helps without adding beats. Wave sign-offs get shorter. The Brute drags up the "after lunch" setup, and the repeating mob lines stay dry so they hold up on a third or fourth go.  
Opener: VIG: Sixteen turns. Three waves. Then lunch.  
scan: Torque switches the scanner on and leaves it on. “I want to see what they do between turns.”  
rootcause: Blitzo pulls one bent staple out of the feeder. %d Tick%s cleared.  
sweep (Fable): Fable runs a sweep through the pile. “Three tickets in a coat. Two are the same ticket. One's already done.” The Brute folds.  
verify, mobs left: TORQUE: “Not signing. I can count %d from here.”  
verify, wave 1 or 2 cleared: Torque: “That's wave %d. Signed.” The team breathes: \+%d Context. The cabinet coughs up wave %d.  
verify, wave 3 cleared (won): TORQUE: “Wave three. Nothing came back. Signed.”  
Vig on a Tick (right): VIG: “Duplicate.” He parks it without looking. The Tick pops.  
Blitzo on a Tick (right): Blitzo stamps a Tick flat. “That's one.”  
Claude/Fable on a Tick (right): %s just does the ticket. The Tick looks betrayed.  
Vig on the Leech (right): VIG: “We're done here.” He cuts the thread mid-sentence. The Leech lets go of everyone's Context.  
Blitzo on the Leech (wrong): Blitzo stamps the Leech. It loves the attention. It replies to everyone.  
Claude/Fable on the Leech (wrong): %s answers the thread. The thread answers back, twice.  
Vig on the Brute (wrong): Vig parks the Brute. It was already parked. That's how it got so big.  
Blitzo on the Brute (wrong): Blitzo stamps the Brute. It's been stamped before. It kept every one.  
Claude/Fable on the Brute, a layer (right): %s does the oldest ticket in the pile. One layer down, %d to go.  
Claude/Fable on the Brute, last layer: %s does the last ticket. No Brute. Just a tidy stack.  
Turn end, Brute: The Backlog Brute drops a ticket from three years ago. It says "after lunch."  
Turn end, Leech and Ticks: UNCHANGED ("The Context Leech drinks. \-1 Context." / "The Ticks file a duplicate." / "The Ticks file a duplicate. There’s no room. It spills.")  
coffee, Ticks on the floor: Coffee. A Tick files a ticket about the mug.  
coffee, no Ticks: Coffee. For once, nobody files anything about it.  
Rule kept: no line mentions a Tick when the count is zero. The no-Ticks coffee line is the only one that plays then.

## creep  (creep\_rises(), into Scope Creep)

Wants: Torque wants it on record that they're done. Vig wants to go home before anyone starts anything. Fable wants a paper copy that proves they finished. Blitzo just wants to know what the paper says.  
\[Party shot. Three signed sheets on the counter. The floor is clear for the first time since nine.\]  
B1 TORQUE: Three waves, three signatures. \[He squares the sheets into a stack.\] That's the backlog.  
B2 VIG: Then it's patch notes and we go home. Nobody start anything.  
B3 FABLE: I sent the closed tickets to the printer. I want a paper copy this time, so when someone asks, we can show them.  
\[The printer starts up. It doesn't stop.\]  
B4 BLITZO: \[He pulls a page from the tray.\] This isn't a copy. "Multiplayer stapler." Who staples with other people?  
B5 PRINTER: STAPLER MATCHMAKING.  
\[The printer heaves up off the desk on a column of its own paper. Scope Creep. Everyone jumps back.\]  
B6 FABLE: \[He looks at the empty tray.\] It kept my copy.  
B7 VIG: \[He holds a flat paw up at the Creep.\] Nobody promise it anything.  
Boxes: 7 (code 6). B6 sets up Fable's sweep line in the incident.

## scope  (battle "scope", rules \_scope\_act / \_park\_line / \_build\_line)

How it escalates: the printer adds a ticket every turn in a fixed order (savequit, biglogo, battlepass, labels, darkmode, onemore, after the opening tray of stapler, credits, matchmaking). Vig's park lines get shorter and flatter down that list, so a player who parks them in order hears him run out of patience. Each line still works alone.  
Opener: VIG: Fourteen turns. Three things ship. Nothing else does.  
scan: TORQUE: “Tagged. MUST SHIP in green, NOBODY ASKED in red. I'll tag the new ones as they come out.”  
freeze: Vig puts a foot on the printer's plug. “Two turns. That's all you get.”  
park a MUST (wrong): Vig parks the %s. Torque taps its green tag and says nothing. It crawls back into the queue.  
park stapler: VIG: “Multiplayer stapler. Parked. It can staple on its own.”  
park matchmaking: VIG: “Matchmaking. For the stapler we just parked.” Parked.  
park biglogo: VIG: “The logo is the size it is.” Parked.  
park battlepass: VIG: “A battle pass. For the coffee machine.” He parks it without reading the rest.  
park darkmode: Vig shuts the nearest drawer. That's dark mode for the cabinet. Parked.  
park onemore: Vig parks “One more thing…” before the printer finishes the dots.  
build credits: %s: “The credits line was missing.” He puts the names back in.  
build savequit: %s: “SAVE says SAVE. Second time today.”  
build labels: %s: “RAW. COOKED. On the label, where people can read it.”  
build an extra (wrong): %s: “Built the %s.” It works. Nobody asked for it. The Creep grows an arm to hold it.  
sweep, musts found: FABLE: “%d of these have to ship.” They're done before he's finished the sentence. “I'll want a copy of that.”  
sweep, none: FABLE: “Nothing on this tray has to ship.” A beat. “Not one.”  
rootcause, no extras (wrong): Blitzo looks for a root cause. There isn't one. It's just work.  
rootcause, extras: Blitzo parks %d extra%s in one go.  
ship, clear (won): TORQUE: “Credits, buttons, labels. Tray's clear.” He uncaps the pen. “Signing.”  
ship, refused: TORQUE: “Not signing.” \+ the reason text, UNCHANGED.  
coffee: Coffee. The printer prints a receipt for it.

## finish  (finish(); choice ids vig / blitzo / fable / torque, RELEASE do\_\*, final "ship")

\[Finale. Four stations. Torque holds the unsigned proof. The Creep looms behind the printer.\]  
B1 TORQUE: Credits, buttons, labels. I've checked all three against the brief.  
B2 VIG: Then that's everything we promised. All four of us on this one.  
B3 TORQUE: UNCHANGED, because it carries the spare-call count: “Clean closes this morning: %d of 5\. That buys %s wrong call%s here. Not %s.”  
HUD lines and buttons: UNCHANGED.

Out of turn:  
torque tapped early: TORQUE: I go last. Closed, found, fixed, then me. Otherwise I'm signing a guess.  
fable tapped first (done \== 0): FABLE: I can't patch it while it's still printing.  
fable tapped before blitzo: FABLE: Patch what, though? We don't know what's causing it yet. \[He looks at Blitzo.\]  
blitzo tapped before vig: BLITZO: I can't find the cause with it still printing at me. \[He looks at Vig.\]

Questions (RELEASE ask; answer buttons unchanged):  
vig: VIG: The last ticket on the tray says “Add a battle pass.”  
  do\_rush: VIG: That was the Creep talking. I heard it come out of my mouth.  
  do\_half: VIG: Nobody ships half a battle pass. Nobody should ship a whole one.  
blitzo: BLITZO: Forty tickets in the feeder. Every one says "after lunch."  
  do\_each: BLITZO: Stamped one. There are forty-one now.  
  do\_lid: BLITZO: Lid's shut. It's printing through the lid.  
fable: FABLE: There's one bent staple in the feeder. I've got a patch ready.  
  do\_driver: FABLE: Rewriting the driver is how this morning started. One line.  
  do\_done: FABLE: An unchecked fix wears off. I've met the Hydra.  
torque: TORQUE: Board says ALL CHECKS PASSED. 0.4 seconds.  
  do\_sign: TORQUE: 0.4 seconds. I've seen that light before.  
  do\_stamp: TORQUE: A stamp's just ink. \[He looks at Blitzo. Blitzo puts the stamp down.\]  
The "As this morning" marks are unchanged, including Torque losing his if False Green shipped.

Commits:  
vig, Scope clean: VIG: Scope's closed. Nothing else goes in.  
vig, Scope had a wrong call: VIG: Scope's closed. It's in writing, so it stays closed.  
blitzo, Backlog clean: \[He holds up one bent staple.\] BLITZO: This. All morning, it was this.  
blitzo, Backlog had a wrong call: \[He holds up one bent staple.\] BLITZO: This. All morning. Even the ones I stamped by mistake.  
fable, Drift clean: FABLE: Patched. Torque?  
fable, Drift had a wrong call: FABLE: Patched. I read the diagnostics properly this time. Torque, would you check it?  
torque, not shipped: TORQUE: Checked against the brief. Signed.  
torque, stats.shipped: TORQUE: Checked against the brief. Signed. \[He glances at Blitzo.\] That one took a minute.  
\[UNAPPROVED\] The blueprint's callback for the shipped path is "Took a little longer than zero seconds." This version pays off "Give me a minute" from False Green instead. Same placement and same condition.  
"ship" (SHIP IT, Together): \[Arms up. The Creep collapses. SHIPPED stamps across the screen. Each fox celebrates in his own way. Draper walks past behind them, cane planted, and gives a small nod.\]

## finish, cleanup  (after SHIP IT)

B1 BLITZO: Fable. Do any of those new tools warm up a sandwich?  
B2 FABLE: I could look into it. After this. \[Cyan light sweeps the floor. All three drawers slide open, and the mess files itself away. The drawers ease shut.\]  
B3 VIG: Gently. All three.  
Boxes: 3 (code 3). B1 pays off the lunch thread. Then the SHIPPED results card, unchanged.

## end  (ending(); card ids "again" / "to\_title")

\[Ending shot. The office is clean and quiet.\]  
B1 The room is quiet again.  
\[The top drawer slides open an inch on its own. A small creak.\]  
B2 VIG: Leave it.  
\[Blitzo jogs to the cabinet and presses a QA label onto the drawer.\]  
B3 BLITZO: Passed.  
\[The drawer opens a little further. Nobody moves.\]  
\[UNAPPROVED\] The blueprint ends on "Don't touch it." / "Working as intended." This draft uses "Leave it." / "Passed.", calling back to the False Green stamp. If Vig prefers the blueprint lines, swap them back; the staging is the same.  
Boxes: 3 (code 3). Then the EPISODE COMPLETE card, unchanged.

## Changelog against v1 (17oJ4a1…)

1\. Source moved from a53486b3 to 48b52a12. The dialogue strings are identical, so no scene breaks.  
2\. False Green: Claude's defenses cut from four to two. B6 is a hopeful theory ("it just knew"), and B9 escalates to him siding with the board. Cut: "just so nobody can say we didn't" and "Okay, it's fast. Fast isn't wrong." The Look branch line "If it holds up, I'm telling everyone…" (a third defense) is now "One minute. I'm timing you." The ship line now ends on the save button instead of a question. The 0.0 seconds, Torque on the pad, silent Vig and the different branch outcomes are kept.  
3\. Every scene now has scene IDs, branch IDs, the wants per speaker and a box breakdown with counts against the code.  
4\. Backlog: new pileup setup ("after lunch" twice) paid off by a new Brute turn-end line and by Blitzo's finale question. Torque's last pileup line now sets up the signature. Wave sign-offs tightened. Opener now ends "Then lunch."  
5\. Scope: new creep beat where Fable's copy is taken by the Creep, paid off in his sweep line. Vig's park lines rewritten as a run that shortens in print order. Build lines call back the save button and the patty labels.  
6\. Smaller fixes: the patty verify-lesson line now answers with a look at Vig; Torque's Hydra scan line is less of a list; one Hydra box merged.  
7\. \[UNAPPROVED\] marks added for the False Green Look lines, Torque's shipped-path callback wording and the ending's last two lines. \[NEEDS ANIM\] list unchanged at 4\.