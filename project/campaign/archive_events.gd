extends RefCounted
## Owner-approved field dialogue. Existing event rooms select one entry for their floor.
const BY_FLOOR := [
	["ARCH_EVT_01", "ARCH_EVT_02"],
	["ARCH_EVT_03", "ARCH_EVT_04"],
	["ARCH_EVT_05", "ARCH_EVT_06"],
	["ARCH_EVT_07", "ARCH_EVT_08"],
]
const EVENTS := {
	"ARCH_EVT_01": {
		"title": "A biography nobody asked for",
		"intro": ["Claude: There’s an entire page about me.", "Torque: Is any of it right?", "Claude: My name. It has my name."],
		"options": {
			"first": {
				"label": "Correct it together",
				"reply": ["Torque: Start with something you can verify.", "Claude: I wrote this morning’s build notes. I can prove that.", "Torque: Excellent. We have one sentence.", "Claude writes the date before he writes anything else."],
				"pair": ["claude", "torque"],
			},
			"second": {
				"label": "Write your own version",
				"reply": ["Vig: What would you actually put on there?", "Claude: That I’m useful sometimes. Wrong sometimes. Still here.", "Vig: There. Better than three paragraphs of credentials.", "Claude leaves the rest of the page blank."],
				"pair": ["claude", "vig"],
			},
		},
	},
	"ARCH_EVT_02": {
		"title": "The README",
		"intro": ["Vig: 'This installation works on every device known to man.'", "Blitzo: Even the toaster?", "Vig: It lists the toaster by name."],
		"options": {
			"first": {
				"label": "Read the rest aloud",
				"reply": ["Blitzo: What does the toaster need, a graphics card?", "Vig: A six-core processor and a sense of adventure.", "Blitzo: Finally. Specs I can meet.", "They are still laughing when the page changes to 'verified.'"],
				"pair": ["vig", "blitzo"],
			},
			"second": {
				"label": "Find out who signed it",
				"reply": ["Torque: No author. No date. No test.", "Vig: I'd want all three before I told somebody to install it.", "Torque: Four. Which toaster?", "Vig writes 'not tested' in the margin."],
				"pair": ["vig", "torque"],
			},
		},
	},
	"ARCH_EVT_03": {
		"title": "The alleged hat",
		"intro": ["Draper: Apparently I wear a hat.", "Blitzo: A very small one.", "Draper: I have never worn a hat."],
		"options": {
			"first": {
				"label": "Help fix the description",
				"reply": ["Claude: I'll change the paragraph.", "Draper: Start with the word 'apparently.' It can go, too.", "Claude: Fair.", "The shelf now describes four foxes and one very particular fox."],
				"pair": ["draper", "claude"],
			},
			"second": {
				"label": "Let Draper write it",
				"reply": ["Blitzo: You've got the pen. Go on.", "Draper: Three eyes. Two ears. No hat. Excellent taste.", "Blitzo: They can't argue with that last part?", "Draper: They can, but they'll be wrong.", "Draper signs it in ridiculously good handwriting."],
				"pair": ["draper", "blitzo"],
			},
		},
	},
	"ARCH_EVT_04": {
		"title": "Two indexes, one staircase",
		"intro": ["Torque: This index says the staircase is on the left.", "Claude: This one says it's on the right.", "Blitzo: I'm looking at a staircase."],
		"options": {
			"first": {
				"label": "Compare the floor plan",
				"reply": ["Claude: The floor plan puts it on the right.", "Torque: Cross out the one that disagrees with what we can see.", "Claude: Done. I wish we'd started there.", "One index earns a neat red strike through its claim."],
				"pair": ["torque", "claude"],
			},
			"second": {
				"label": "Walk it with Blitzo",
				"reply": ["Blitzo: Right foot, left foot, staircase. Shall I write a paper?", "Torque: Just mark the corner. That's enough.", "Blitzo: Best documentation I've ever done.", "Torque marks the position they actually walked."],
				"pair": ["torque", "blitzo"],
			},
		},
	},
	"ARCH_EVT_05": {
		"title": "Five sources",
		"intro": ["Claude: Five references agree with this claim.", "Torque: Where does the first one get it?", "Claude: From the fifth."],
		"options": {
			"first": {
				"label": "Follow the references",
				"reply": ["Torque: One, two, three, four...", "Claude: And back to one. That's a very expensive way of saying 'trust me.'", "Torque: File it under 'needs evidence.'", "Claude draws a small circle around the entire citation list."],
				"pair": ["claude", "torque"],
			},
			"second": {
				"label": "Explain it without citations",
				"reply": ["Vig: Forget the footnotes. What do we actually know?", "Claude: Someone printed it.", "Vig: Good. Start there.", "Claude writes one honest sentence instead of five references."],
				"pair": ["claude", "vig"],
			},
		},
	},
	"ARCH_EVT_06": {
		"title": "A credit nobody earned",
		"intro": ["Draper: Who put 'the Archive' in the credits for our work?", "Vig: The Archive, presumably.", "Draper: Of course."],
		"options": {
			"first": {
				"label": "Repair the panel",
				"reply": ["Vig: Only the names that belong there.", "Draper: And the same size type for everyone.", "Vig: Even you?", "Draper: Especially me. It looks better.", "The corrected credit panel gives each member room to breathe."],
				"pair": ["draper", "vig"],
			},
			"second": {
				"label": "Read the original signatures",
				"reply": ["Torque: I've got the original notes. Let's match the work to the signature.", "Draper: Leave the misspellings. That's how we know it's ours.", "Torque: Confirmed. Authentic and mildly embarrassing.", "Draper puts the notes back in their sleeves."],
				"pair": ["draper", "torque"],
			},
		},
	},
	"ARCH_EVT_07": {
		"title": "The draft that bit back",
		"intro": ["Blitzo: Is that one of our rejected drafts?", "Claude: The one with the teeth? Yes.", "Blitzo: I thought we'd deleted that paragraph."],
		"options": {
			"first": {
				"label": "Save it as an honest failure",
				"reply": ["Claude: We should keep a note of why it failed.", "Blitzo: 'Unexpected teeth.'", "Claude: And what we learned from them.", "A small warning gets filed beside the draft, not inside the finished work."],
				"pair": ["blitzo", "claude"],
			},
			"second": {
				"label": "Tag it as unsafe",
				"reply": ["Torque: Separate shelf. Rejected. Not for use.", "Blitzo: Does it need a sign?", "Torque: It needs a lid.", "Blitzo finds an empty box and writes 'NOT THE BUILD' on top."],
				"pair": ["blitzo", "torque"],
			},
		},
	},
	"ARCH_EVT_08": {
		"title": "The last line",
		"intro": ["Vig: Here's the last page. It has an answer for everything except one question.", "Draper: What question?", "Vig: 'What happens next?'"],
		"options": {
			"first": {
				"label": "Write what we know",
				"reply": ["Torque: Don't fill it in for the sake of filling it in.", "Vig: 'We don't know yet.'", "Torque: That'll do.", "Vig closes the book. Nothing changes on the page."],
				"pair": ["vig", "torque"],
			},
			"second": {
				"label": "Leave room for an answer",
				"reply": ["Draper: Give it a line. A nice long one.", "Vig: So someone can write an answer later?", "Draper: When we've got one worth writing.", "For once, the Archive leaves a space empty."],
				"pair": ["vig", "draper"],
			},
		},
	},
}
