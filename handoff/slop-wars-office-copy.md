# Slop Wars: private oak-office copy
Base: `48b52a12fdba781ed7e22d7acb9071ea45dd8cb1`. Art-only experiment; no merge, itch update, public release, or edit of Claude's Vig lane. Full replacement room intentionally not wired.

## Recovered pieces
Both models were extracted from the studio's saved editable 21 × 16 m office master, `Slop-Wars-office-facade-furniture.blend`. The cushioned chair includes the original CC0 Creative Trio chair ([86 Household Items](https://opengameart.org/content/86-household-items)) and studio-made cushion; the table is original studio geometry, with a flat warm-wood fallback for the Blender procedural material. No Nano output or newly purchased mesh in these files.

- `project/models/office-copy/oak-planning-table.gltf`: 156 triangles; SHA-256 `e35130aafa07be61baba6ae1309684cab3a297f6ffd4c6d6e963a63582fb7716`.
- `project/models/office-copy/office-chair-cushioned.gltf`: 276 triangles; SHA-256 `59ebf5c6f940a46b0cfb272f3b9bb8e7289fdd684e29a789bd200d74d0bc3409`.

Both imported and instantiated in a minimal Godot 4.8 stable Compatibility project. The isolated test of the extracted `_table()` setup failed for the old placeholder, then passed for the replacement: tabletop Y 0.98 and footprint 1.2408 × 1.24 before the existing 1.3 gameplay scale. The patched stage mounts the mesh under the same Patty table node; the plate and gameplay props are unchanged. **Not full-play verified.** The chair is an available asset, not placed: confirm which chairs already come inside the desk models and swap without overlapping their furniture or the existing fox paths.

## Nano Banana brief (reference art only)
Use the approved oak-office render as the visual source, and use actual opening and Patty screenshots only for camera/clearance. Make one cohesive furnishing pack: a warm wood planning table, upholstered task chairs, coordinated desks, a bookshelf, readable practical lamps, and cohesive work props. Return a neutral front/side/three-quarter sheet for table and chair first, plus one matched opening-wide furniture placement view. Preserve visible grain, softened edges, upholstered seat backs, consistent scale, warm oak plus dark metal, recognizable studio sign/exit and the existing practical staging. Keep the table edge, chairs and desk clutter out of fox silhouettes and Patty's interactive plate zone. Do not alter cast, logos, dialogue, UI, or gameplay. No characters in the reference sheets. No render should be described as game footage. Flag any uncertain placement instead of inventing measurements.

## Private in-engine review
Use Godot 4.8 stable and the exact branch head. Trial the furniture at the existing camera marks, not by dropping the much larger Blender room into the game. Capture identical before/after opening wide and Patty shots in portrait; confirm plate labels remain clear, the actor paths are unobstructed, and the old table does not duplicate the new one. Play opening through Patty using normal controls and keep advancing unchanged. Independently verify before merging or releasing; no generation spending authorized by this handoff.
