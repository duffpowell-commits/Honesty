# Skin

What every box, button, map icon and name plate is made of, so the screens match the studio behind them (Duff, Dec 29, 2026:
"match art throughout the entire game in the style that we've locked in").

- `plate.gd`: one StyleBox for all of it. `Plate.make(color, slant, edge, radius)` turns the colour a screen asks for into a
  material: dark or quiet colours are walnut, the studio's gold is brass, anything else is enamel. It keeps the rect and the slant it
  is given, so it never changes a layout. `ink()` says whether light or dark letters read on it.
- `walnut.png`, `brass.png`, `enamel.png`: grey grain that tiles, painted by `tools/skin/make_skin.py`. No downloads.
- `icons/`: the floor map's rooms, and `duff.png`, his office door. Built and lit by `tools/skin/icons.py` on the same kit as the
  rooms (`tools/sets/setlib.py`; needs `bpy`).
- `title/logo.png` is the gold logo Duff picked on Dec 22, cut from the approved file.

Used by `campaign/ui.gd` (`UI.style`, `UI.panel`, `UI.button`, `UI.nameplate`) and `episode/hud.gd` (`_board`, `_button`).
