# Title art (sideways)

When the screen is sideways (wider than 1.15x its height) the title's whole backdrop is one of these
paintings, approved by Duff on Dec 19, 2026 (GPT's "Option 4" widescreen title, Drive folder "Slop Wars —
GPT Title Screen Approval (Dec 19, 2026)"). They are used exactly as delivered: never redrawn, warped,
stretched or animated.

| File | Size | SHA-256 | Drive file |
| --- | --- | --- | --- |
| `wide_16x9.png` | 2736x1539 | 6630f453c5d5e6105d992d9e42d0e7cc31a98f2e2a95d0bba84b88e0a8aa8a3b | 11WRQNUNzrOhqI_gC1Ssdj3psF1JB9bae |
| `wide_ultra.png` | 3328x1536 | d7012f5f46440535adf50caddf4cab6f7ec24bcec8ca21f26f8cef655a44ad75 | 1_lt3iDaeyqEQBZCNRt4k3zerwDiKp0bV |

How they are shown (`episode/hud.gd` `_wide_title`, `backdrop_rect`):

- The painting nearer the screen's shape is used: 16:9 for 1920x1080 and tablets, the ultrawide one for
  phones held sideways (844x390 is 2.16:1, the ultrawide is 2.17:1).
- It covers the whole screen, but the lettering and the five foxes (each painting's keep box in
  `episode/episode.gd` `WIDE_ART`) are never cut, and the row of buttons always has room on the table
  under them. If covering can't do both, the painting moves, then shrinks just enough, with espresso at
  the edges (very wide 21:9 screens, near-square ones).
- The menu (the episode line, then New game / Continue / The campaign / Settings in one row) sits over the
  calm table along the bottom, as in the approved mockup (Slop-Wars-Option4-Landscape-Title-Treatment-844x390.png).
- Motion: the composed screen fades in once (0.35 s) after the studio splash, and the first button has a
  slow brass glow (opacity only). Nothing else moves; reduced motion turns both off.

Upright, the title is the card over the office scene, unchanged. Checked by `tests/title_layout.gd`.
