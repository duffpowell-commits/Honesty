# T-057: Vig's third-eye blink, every frame, from the frozen review build

For Torque. Rendered from the exact frozen runtime, not from the source tree: `index.pck` taken out of
`review/t057/build/Slop-Wars-T057-acd2432-web.zip` (ZIP 66,121,993 bytes, SHA-256
79f389b8ee19a257b5a59d156609a36a392d9acc72c00c144e18c304afe2ee63; index.pck SHA-256
963e25b5e7c41019f3afdba19f99b5dff402f0676265be70491bd0cfb9306d9b), run in official Godot
4.8.stable.official.6b1d9928d with `--main-pack` and `--fixed-fps 30`, so every saved frame is one thirtieth
of a second of game time. Source acd24326 and the frozen ZIP are unchanged; this folder only adds evidence.
The capture script is `blink_pck.gd.txt` (it boots the episode, taps New game and saves frames).

## What it shows
- `blink_frames_closeup.png`: a camera close to Vig's face, frames 141-149, 191-199 and 211-219. Each blink
  goes open, half, fully closed, half, open. Fully closed is a single frame each time: 145 (4.83 s after New
  game), 195 (6.50 s), and 215 (7.17 s, his own ThirdEyeBlink in play idle after the hand-over).
- `closeup_frame140_open.png` and `closeup_frame145_closed.png`: the full frames, HUD included.
- `vig_third_eye_closeup_frames105-216_30fps.mp4`: the close-up, frames 105-216 (3.5-7.2 s) at game speed.
- `vig_third_eye_blink1_frames138-151_one_fifth_speed.mp4`: the first blink at one fifth speed.
- `blink_frames_game_camera.png`: the same moments through the game's own camera at 844x390, enlarged 5x.
  The third eye is a few pixels wide there; its white is gone on frames 143-146 and back by 150.
- `closeup_frames.log`: per frame, the clip, its time and the lid's ThirdEyeClosed / ThirdEyeHalfClosed values.

## Why a slow capture misses it
The blink is the rig's own timing: about 0.27 s with the lid lowered, fully shut for one frame (33 ms at 30 fps).
A capture slower than about 15 frames a second will usually land on an open or half-lowered frame.
Builder evidence only, not a review verdict.
