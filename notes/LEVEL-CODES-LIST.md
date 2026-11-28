# Level codes (spoilers)

The list is kept here, outside `docs/`, so it isn't on the GitHub Pages
site with the game. How the codes are made is in
[docs/LEVEL-CODES.md](../docs/LEVEL-CODES.md), and they come from
`src/atlantis/codes.asm`. Each code depends only on its level number, so
the list changes only if that formula does. Level 1 has no code.

| Level | Code | Level | Code | Level | Code |
|---|---|---|---|---|---|
| 2 | TLTTDL | 9 | KKHCKF | 16 | KHJDPU |
| 3 | FDCGGR | 10 | ASEHEC | 17 | BPKDRD |
| 4 | DHSSJU | 11 | UBELAA | 18 | UFPLAG |
| 5 | LDLAGD | 12 | GPGFPP | 19 | GULSTL |
| 6 | CRBRPJ | 13 | SUGJAR | 20 | SDPCET |
| 7 | PFCUKP | 14 | EKKEUH | | |
| 8 | CUELRL | 15 | CDPFFC | | |

## The Trigon code

**KRAKEN.** The Atlantis ending shows it after the city, and Trigon's
menu asks for it before level 1. It is the `GATE_WORD` macro in
`src/atlantis/codes.asm`, shared by both games. It has an N, which no
level code has, so it never clashes with one.

## Trigon's level codes

Trigon's codes are made the same way with its own keys (`CODE_KEY_*`
under `IFDEF TRIGON` in `codes.asm`), so no Atlantis code opens a Trigon
level, and none of them shares more than three letters in place with
any code of either game.

| Level | Code |
|---|---|
| 2 | KTHSKB |
| 3 | CGDRBU |
| 4 | PFTGLF |
| 5 | RTEPDR |
| 6 | FHUBDS |
| 7 | TALTGA |
| 8 | HEHDTA |
| 9 | JJLTFA |
| 10 | BGEDDF |
| 11 | PTAGAS |
| 12 | RSLBJG |
| 13 | EGDHRR |
| 14 | DGTEFA |
| 15 | EPLUBS |
| 16 | SLLRLK |
| 17 | GEURSD |
| 18 | JKSJTT |
| 19 | AHPPKS |
| 20 | KGRSAC |

Trigon's levels each start at (the score a code starts at): 1 at 0, 2 at
150, 3 at 400, 4 at 800, 5 at 1,375, 6 at 2,050, 7 at 2,800, 8 at 3,625,
9 at 4,550, 10 at 5,550, 11 at 6,700, 12 at 7,950, 13 at 9,275, 14 at
10,675, 15 at 12,175, 16 at 13,750, 17 at 15,400, 18 at 17,150, 19 at
18,975, 20 at 20,875. Finishing level 20 (22,875)
ends the game (Trigon 0.9.03 and before: 27,950; Trigon 0.7.0 and before:
level 10, at 8,450).

## The Finale code

**CINDER.** Trigon's ending shows it when level 20
(`CFG_ENDING_LEVEL`) is finished: the third game, Finale, will ask for
it. It is `FINALE_WORD` in `src/trigon/ending.asm`. Like KRAKEN it has
an N, so it never clashes with a level code; no two codes of either
game share more than three letters in place.

## Finale's level codes

Finale (`src/finale/`) asks for **CINDER** before level 1 (its
`GATE_WORD`, `src/finale/codes.asm`). Its level codes have their own keys
(`CODE_KEY_SUM $17D2B`, `CODE_KEY_MIX $2E84F1`), and no Finale code shares
more than two letters in place with any Atlantis or Trigon code, KRAKEN or
CINDER, but for level 9's GUAHCL, which shares three (G, U, L) with
Atlantis level 19's GULSTL. Each game takes only its own codes, so neither
opens the other; new keys would change every Finale code.

| Level | Code |
|---|---|
| 2 | GJTCUT |
| 3 | UCGREE |
| 4 | FUAJTF |
| 5 | CTJPAP |
| 6 | LCKSSS |
| 7 | ARJRJD |
| 8 | KKFTAU |
| 9 | GUAHCL |
| 10 | TDAPAG |

Finale's ten levels start at: 1 at 0, 2 at 120, 3 at 280, 4 at 495, 5 at
795, 6 at 1,125, 7 at 1,490, 8 at 1,890, 9 at 2,320, 10 at 2,785.
Finishing level 10 (2,950) shows the ending (before the shorter levels:
level 10 at 3,600, the end at 3,800). A diver blown up is 20 points, so
a level is about 6 (level 1) to 23 (level 9) divers, less the bombs,
missiles and Lance kills; level 10 is about 8.

## Targets (spoilers too)

The score each level starts at, which is the score a code starts the
game at. Each is the last plus that level's points in `CFG_LEVELS`
(`src/atlantis/config.asm`), so these move if the table does; the codes
above don't.

| Level | Starts at | Level | Starts at |
|---|---|---|---|
| 1 | 0 | 6 | 1,575 |
| 2 | 100 | 7 | 2,200 |
| 3 | 275 | 8 | 2,900 |
| 4 | 575 | 9 | 3,700 |
| 5 | 1,025 | 10 | 4,625 |

From level 10 the last row repeats: 1,150 more for each level (level 11
starts at 5,775). (Atlantis's shorter levels, 0.9.93.)
