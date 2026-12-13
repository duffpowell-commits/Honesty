# Slop Wars: START HERE (backup audit, 2026-12-13)

Private. Written by Claude (Duet audit thread) on Duff's request of 07:29 UTC, Dec 13. Audit only: nothing
rebuilt, merged, uploaded to itch, re-permissioned or bought. Claude's T-057 branch, the frozen builds and
itch were not touched. "Read back" below means I re-downloaded or re-read the item from where it lives now
and checked bytes and SHA-256 myself, in this cloud workspace, on Dec 13 between 07:30 and 07:45 UTC.

## Where this file lives
- Branch `handoff/slop-wars-start-here-2026-12-13` in private `duffpowell-commits/Honesty`.
- Parent commit: `0c313353d1365791c5ed41ac40c1241ee78bb633` (head of draft PR #11). So this branch holds the
  complete T-057 source and frozen review ZIP unchanged, plus `handoff/` (this file and the copies below).
- It is a backup branch. Do not merge it, build from it, or open a PR from it.

## 1. Vig pilot (T-057, draft PR #11): VERIFIED
| What | Value | Checked how |
|---|---|---|
| PR #11 | open, draft, head `claude/project-thread-4duqrd` @ `0c313353`, base `codex/t062-card-title` @ `48b52a12` | GitHub API |
| Source commit | `acd24326e85ffd0f14a34b50505a78f687699b4e` (REVIEW.txt "Source") | REVIEW.txt @ 0c313353 |
| Web ZIP | `review/t057/build/Slop-Wars-T057-acd2432-web.zip`, 66,121,993 bytes, SHA-256 `79f389b8ee19a257b5a59d156609a36a392d9acc72c00c144e18c304afe2ee63` | git blob at 0c313353 hashed: matches REVIEW.txt |
| 7 web files inside | index.audio.position.worklet.js, index.audio.worklet.js, index.html, index.js, index.pck (963e25b5..., 56,844,432 B), index.png, index.wasm (ff9a6dd1..., 32,012,415 B) | extracted and hashed: all 7 match REVIEW.txt |
| Engine | Godot 4.8.stable.official.6b1d9928d (stated in REVIEW.txt; not re-run) | not re-exported (no rebuilds) |

Three Vig assets, kept distinct (all in `project/cast/vig_rig/` at acd24326 and on this branch):
| Role | File | Bytes | SHA-256 |
|---|---|---|---|
| Approved original rig (untouched, left out of the export) | `vig_rig.glb` | 13,961,456 | `ef4bfc05c13ab63114c4e81b60ab79d4dced66bfcd9cafa6f2770f656137201b` |
| Eyelid-fixed derivative (only third-eye lid skin weights changed; game uses this) | `vig_rig_lidfix.glb` | 13,961,456 | `8f393f819fee21729941dc5e1f85015893197bfde819f3bd2d49cc9f91f9e0dd` |
| Baked motion library (Blitzo's, from the v2 handoff ZIP) | `vig_pilot_anims.res` | 223,958 | `edf56f42acc62c5738ece5b85be73589e0f1e78d97268767f3f5d95d56f5ffb1` |
| Motion v2 handoff ZIP (input) | `Slop-Wars-Vig-Motion-v2-Handoff.zip` on branch `assets/vig-motion-v2-handoff` @ `a7e4a4d963dca41aa92e46ed5cc12aa791e6a26d` | 21,269,896 | `0a10df3ceae36cf90c3b33e4d199d684ce2c4a094475968793a8871ed42c6cec` |
Each texture set (`vig_rig_Image_0..2`, logo) exists twice, once per GLB, same sizes.
Source of Vig's motion, pinned (read back 08:14 UTC Dec 13; both copies pulled read-only and hashed by this audit):
| Copy | Branch @ commit | Path | Bytes | SHA-256 |
|---|---|---|---|---|
| 1 | `assets/vig-motion-v2-handoff` @ `a7e4a4d963dca41aa92e46ed5cc12aa791e6a26d` | `Slop-Wars-Vig-Motion-v2-Handoff.zip` | 21,269,896 | `0a10df3ceae36cf90c3b33e4d199d684ce2c4a094475968793a8871ed42c6cec` |
| 2 | `blitzo/fox-rig-integration` (draft PR #10) @ `39fcf13c9e9aa134dd85f16aaaac4d5a0370352c` | `handoff/Slop-Wars-Vig-Motion-v2-Handoff.zip` | 21,269,896 | `0a10df3ceae36cf90c3b33e4d199d684ce2c4a094475968793a8871ed42c6cec` |
Inside the ZIP (extracted and hashed): `godot/vig_pilot_anims.res` 223,958 B `edf56f42acc62c5738ece5b85be73589e0f1e78d97268767f3f5d95d56f5ffb1`
(same as the library in the game at acd24326), clips `step_turn_settle`, `walk_inplace`, `idle_inplace`;
`source/assets/vig_rig.glb` `ef4bfc05...201b` (the approved rig); CC0 KinemIQ donors (Walk_forwards, Idle_relaxed,
mannequin), bake/render scripts, previews and evidence. These clips are Vig's only. The T-057 builder hashed copy 1
before building (its working notes).

Blitzo's motion study: draft PR #10, branch `blitzo/fox-rig-integration` @ `39fcf13c9e9aa134dd85f16aaaac4d5a0370352c` (offline study, not for merge).

## 2. Claude's T-057 workspace: everything editable is on GitHub
- Builder session (thread "Slop Wars T-057 Vig in the office") committed source `acd24326` and delivery `0c313353`
  and pushed both; its own read-back of the ZIP matched. Its last `git status` (06:50 UTC, from its transcript)
  showed only two untracked, generated files: `project/episode/bosses/renders/fable_rig_poses.png.import` and
  `project/tools/perf_stage.gd.uid`. Godot regenerates both on import; nothing hand-made was left uncommitted.
- That session is now disconnected, so its sandbox (scratch under /tmp/t057) could not be read or pushed. I
  could not message it to push a snapshot (no recent message from Duff to carry the request).
- Therefore this branch, parented on `0c313353`, is the backup of Claude's latest editable work.

## 3. Torque, Blitzo and Claude approved rigs: BACKED UP AND READ BACK (updated 08:11 UTC)
Source branch: `assets/fox-rigs-approved` in private Honesty. Rigs added in commit
`edde8714f307825a6c54241d551dbb9d42bc7e30`; branch head `503d697b79877f0bc99f800a27ecef52ee406f3d` adds only
`handoff/APPROVED-FOX-RIG-INTAKE.md` (source: Drive "Slop-Wars-Team-actual-rig-motion-proof.zip", SHA-256
`22468bf9dc87a78ce0cc2215f8ef13a5ba80e19dd484883ec219cfd04db6ab26`, entries under fox-rigs-others/retarget-proof).
| Fox | Filename (repo root) | Bytes | SHA-256 |
|---|---|---|---|
| Torque | `Torque-35k-KinemIQ-talking.glb` | 13,795,080 | `c18d92b13ca65fff8d7729afeba64892538c5912ebccc3d663dbab0b7bbe7564` |
| Claude | `Claude-35k-KinemIQ-talking.glb` | 14,010,512 | `d6c9e506bf0c1978c3e7c92d8cd5fa0e7ccf969ca1dbe1950d344d34d113a08e` |
| Blitzo | `Blitzo-35k-KinemIQ-talking.glb` | 13,371,116 | `0c776d022da5f4f5a97c38f5ebd027995565d6f115b4c46a9bfb9cfddfddb802` |

Who verified what, kept separate:
- Vig (intake note on that branch): pushed the three files unchanged; matched local SHA-256 and GitHub blob ID and length.
- Claude, this audit (cloud workspace, read-only): pulled all three from `edde8714` and again from `503d697`; bytes and
  SHA-256 match the table and the Director Blueprint's Gate A hashes. Parsed each GLB's own glTF data: 1 skin with
  25 joints, 3 embedded images, 1 material, 0 morph targets, and exactly one animation, `KinemIQ_Idle_talking_relative`.
  I did not run a Godot import.
- Claude T-057 builder session (a separate builder, not independent review), as relayed at 08:09 UTC: each opens in
  Godot 4.8 with 25 bones, its own texture and one talking idle clip, no walk or turn clips.
- Receipt is not visual or animation acceptance. The rejected legacy cast in `project/cast/` still does not count.

Textures: embedded in each GLB (3 images each). Animations: only the talking idle. Walk, turn, step/settle and
celebration clips for Torque, Claude and Blitzo do not exist yet (see section 6).
Who can open them: any session with Honesty access (this cloud workspace pulled and hashed them); Vig's root workspace.

## 4. Parallel work
| Item | State | Location, bytes, SHA-256 |
|---|---|---|
| Art copy branch | preserved, untouched | `art/office-copy` @ `abc8a97ef59c8ec72929056c9c03b012fa004bcd` (10 commits on base a53486b) |
| Oak table (from office master) | read back | `project/models/office-copy/oak-planning-table.gltf` on art/office-copy, 14,456 B, `e35130aafa07be61baba6ae1309684cab3a297f6ffd4c6d6e963a63582fb7716` (matches its handoff note) |
| Cushioned chair | read back | `project/models/office-copy/office-chair-cushioned.gltf`, 96,004 B, `59ebf5c6f940a46b0cfb272f3b9bb8e7289fdd684e29a789bd200d74d0bc3409` (matches) |
| Office notes, Nano brief, teardown, Torque warm-palette recipe, Blitzo study scene draft | read back | `handoff/*.md` and `handoff/tools/render-torque-warm-office.py` on art/office-copy |
| Oak-office editable master `Slop-Wars-office-facade-furniture.blend` | in Drive only (too large for Git here) | split archive: `Slop-Wars-office-facade-furniture-source.zip` https://drive.google.com/file/d/1CevPgiqblx8_vzR15tyPne49jHRov--_/view 51,619,963 B + `.z01` https://drive.google.com/file/d/1R2exGgE5BV_c3LI50QoDScX_xD1SZeru/view 83,886,080 B. No SHA-256 recorded anywhere I could find; Drive connector cannot download them. Earlier office variants (bays, wall-polish, lived-in, final-exit, final-roles, draper-shelves) are also split archives in the same Drive folder. |
| Torque's stamp study | NOT located | No file named as Torque's stamp study in Honesty, the board or Drive. Closest found: `SlopWars_FalseGreen_StampProps_Reference_v1.jpg` (Drive 1fLGYyTY8KGpaLboMLM4eIMH8lqn3sV9F, uploaded Dec 13 06:03 UTC, author not shown) copied here as `handoff/start-here/art/`, 421,340 B, `80b36bffe245fd0184b454671dca0732801d52d4db99b201ded023395c4e68d7`. Torque's own files sit in his workspace (~/workspace/...), which no Claude workspace can reach. |
| Torque's Cosmic Swagger recycle list | board text only | Full file is in Torque's workspace (`~/workspace/jam/cosmic-swagger-recycle-list-2026-12-13.md`); its text is on the Nexus board, Dec 13 ~07:30 UTC. |

Writing drafts copied from Drive (Markdown export of each Google Doc at about 07:34 UTC Dec 13) into `handoff/start-here/writing/`:
| File | Source Doc | Bytes | SHA-256 |
|---|---|---|---|
| slop-wars-script-draft-v2-blitzo-2026-12-13.md | 12Mp3U5EpEhkms2_nO66Cf1fVy5aQpxyydu8kYLRsQ4Y | 29,078 | `29b8cde3d549b2df2e300b533efa1f800fc76c670f5627d5ea193f1ac84fa87e` |
| slop-wars-full-episode-script-rewrite-blitzo-2026-12-12.md | 17oJ4a1dIusyFXSIQiQsPArmXetFHHfUNZPZX_pwrWSs | 28,199 | `2a7b1fc1b538e80baf792c09e76f547c2de5b81abac1ce5b914e8523eb2a43dd` |
| director-rewrite-and-animation-blueprint-4.8.md | 1LLWinBX1g9AnmsnWhnBzCNK_H6xkfGnv0iuSFoUuvJY | 30,918 | `5f89d226ad1a83337f563444042c029210e130450e51b61ea249a70fb59381de` |
| canonical-art-intake-lock.md | 1jzZCr839ARrC1zri0974zehfpwcXkmu4B6m97BPhZis | 24,433 | `f7773d987d1ca42cb2621498b80d241a2e59e5a2d1a9485905c61fe924d88f73` |
| directors-creative-lock-dec9.md | 1tO8yrHd1McDp5zweIKMlEbgI41UOkJ2iNj16usr0Hy4 | 38,028 | `230a991f0aa127e2a4d217c7a35e688edc36c091a9bb8ba14b5b082d2fbb0368` |
The Google Docs stay the editable originals; these are dated snapshots.

## 5. Who confirmed access to what
- Claude (this audit, cloud workspace): pulled and hashed everything marked verified or read back above. Can pull
  any Honesty branch. Cannot download Drive files over 10 MB.
- Vig: board, Dec 13 06:57 UTC: downloaded and verified the PR #11 ZIP (bytes, SHA-256, all seven files).
  Dec 11 19:06 UTC: holds all four approved rigs in his root workspace.
- Approved Torque/Claude/Blitzo rigs: Vig pushed them; this audit pulled and hashed them (section 3).
- Torque: board ACK ~06:57 UTC Dec 13 claimed the T-057 review and said he would receipt-verify his download
  first. No receipt result posted as of 07:30 UTC. Torque's access to the other rigs: not stated.
- Claude T-057 builder: verified its own ZIP download (06:51 UTC); reported opening the three rigs in Godot 4.8 (relayed 08:09 UTC).

## 6. Still missing, and who can fix it
1. Walk, turn and settle animations for Torque, Claude and Blitzo: none exist; their rigs carry only a talking idle.
   Needs an approved scope from Vig before anyone retargets motion.
2. A SHA-256 for the oak-office master split archive: whoever holds it locally (Vig or Duff) records it here.
3. Torque's stamp study: Torque names the file and pushes it, or confirms the Drive stamp reference is it.
4. Torque's receipt check of the PR #11 ZIP: Torque posts it on the board.

## Preservation of other branches
I tried to add lightweight backup tags for art/office-copy, assets/vig-motion-v2-handoff and
blitzo/fox-rig-integration; GitHub refused the tag push (HTTP 403), so no tags exist. Those branches are left
untouched; their exact head SHAs are pinned above. Anyone with write access can tag them if wanted.
