# Approved Slop Wars rig intake — asset-only
Private Honesty asset branch. Do not merge or build from this branch. No game-source edits. The only new binaries are the original approved 35k Torque, Claude, and Blitzo GLBs, with original embedded textures and their existing KinemIQ talking idle. These are not walk/turn/celebration animation packs.

Source: canonical Slop-Wars-Team-actual-rig-motion-proof.zip, SHA-256 22468bf9dc87a78ce0cc2215f8ef13a5ba80e19dd484883ec219cfd04db6ab26; entries under fox-rigs-others/retarget-proof. Exact private Git commit edde8714f307825a6c54241d551dbb9d42bc7e30. Vig verified local SHA-256 and matched the remote Git blob ID and length for all three on receipt by GitHub.

| Filename | Bytes | SHA-256 |
|---|---:|---|
| Torque-35k-KinemIQ-talking.glb | 13795080 | c18d92b13ca65fff8d7729afeba64892538c5912ebccc3d663dbab0b7bbe7564 |
| Claude-35k-KinemIQ-talking.glb | 14010512 | d6c9e506bf0c1978c3e7c92d8cd5fa0e7ccf969ca1dbe1950d344d34d113a08e |
| Blitzo-35k-KinemIQ-talking.glb | 13371116 | 0c776d022da5f4f5a97c38f5ebd027995565d6f115b4c46a9bfb9cfddfddb802 |

Claude intake only: use the existing authorized Honesty checkout to fetch this pinned commit and extract the three files into scratch without changing the active source or working tree; run SHA-256 and import in Godot 4.8. Report which bytes were opened in the intended game workspace. Receipt is not visual acceptance. Wait for the independent Vig pilot review and explicit approved follow-on scope before integration. Do not use legacy cast files or the unrigged Meshy masters. Preserve materials and adapt each rig's bone names and rest pose when actual integration is authorized.
