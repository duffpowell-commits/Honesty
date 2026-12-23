# The smaller foxes: what was looked at

The models here are the ones at `0b727af`, except in `ears.jpg`: the ears were changed after the other pictures were taken. "Before" is #33 at `fb8e9c4`. Everything is drawn by Godot 4.8 on a computer without a screen, not on a phone.

| File | What it shows |
|---|---|
| `faces.jpg`, `dialogue.jpg`, `fight.jpg` | Before and after, standing still |
| `motion-walking.jpg` | The crew walking in to a fight on the game's own camera, before and after, same frames. In the second pair of rows Draper is near left and Vig near right |
| `motion-talking.jpg` | The game's face shot, a shrug, the mouth opening and shutting and a blink, before and after. The script moves the mouth; nothing in the game does yet |
| `ears.jpg` | The ear fur, before and after `tools/rig/soft_ears.py` |
| `motion.txt` | How far each of those pictures is from the one before |
| `levels.jpg` | Every simplified copy of every fox, forced on, 2.7 m from the camera, with its triangle count |
| `levels.txt` | Each copy's triangles and `edge_length`, and the triangles Godot really draws from 1.6 to 34 m |
| `switch.txt`, `switch.jpg` | 368 frames in a row at 844x390: the crew walking in, the fight camera going round them, in to a face and back out, each drawn as played and with every fox held at full detail |
| `cracks/<fox>.jpg` | Walking, blinking and opening his mouth on magenta: 8 sides, 6 distances. White rings are the 17 pixels the first count found |
| `cracks/outline_*.png` | The same 480 pictures as outlines, one pixel for one pixel |
| `cracks/count.py`, `count.txt` | Counts background showing inside a fox. Run it on the outlines to check it |
| `scripts/` | The four scripts that took the pictures. Copy one to `project/tests/` to run it |

## What it says

- **Cracks:** 27 single pixels in 240 pictures, out of 5.2 million fox pixels, and no two of them touch. A crack would be a run. The 17 posted on the PR before came from a script that wasn't kept, with a slightly different rule. Go by this count: its rule is written down and anyone can run it.
- **Copies on screen:** in a fight the furthest fox is 11.3 m from the camera (`switch.txt`'s run). The distances in `levels.txt` were measured with a wider lens (50 degrees) than the fight's 39.4, so in play a copy comes in further off than they say. At 2340x1080 every body is still the full one there, and only faces and paws have gone to a copy. At 844x390 Draper's body goes to copy 1 at the back of the ring. Copy 2 of a body never comes up at either size in the game's own shots.
- **Copies 3 to 5** drop ears, hair, hands and feet when you force them on close up, as the sheet shows. They're for a fox a few pixels high.
- **Triangles:** a fox still draws about as many as before in play, 42,000 to 54,000 each at 2340x1080. This change saves download and video memory, not triangles.
- **Shading:** with a face or paw shape on, 10,000 to 22,000 of 2.5 million pixels differ by more than 32 of 255. With every shape off, checked on one frame of each fox, it's 950 to 2,600. The old models changed the shading of the whole body whenever one shape was on. The new ones keep the resting shading, so the light on Blitzo's hood stays as it is when he stands still.

- **Switching while it moves:** in those 368 frames a body changes copy in mid-shot five times, always Draper's, at 844x390. In any frame at most 97 of 329,160 pixels differ from full detail by more than 32 of 255.

## Not covered

A real phone: frame time, memory and how it looks in the hand.
